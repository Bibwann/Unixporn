//! Panneau terminal VTE4 durci : tactile Wayland, pinch-to-zoom, Ctrl+molette, Ctrl+C/V intelligent.

use gtk4::gdk;
use gtk4::gio::{self, prelude::*};
use gtk4::glib;
use gtk4::pango;
use gtk4::prelude::*;
use std::cell::Cell;
use std::fs;
use std::os::fd::AsRawFd;
use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::process::Command;
use std::rc::Rc;
use vte4::prelude::*;

use crate::config::{home_dir, ConfigStore};
use crate::theme::ThemeManager;
use crate::trail::create_cursor_trail;

const ENV_A_NETTOYER: &[&str] = &[
    "KONSOLE_DBUS_SESSION",
    "KONSOLE_DBUS_SERVICE",
    "KONSOLE_DBUS_WINDOW",
    "KONSOLE_VERSION",
    "KONSOLE_PROFILE_NAME",
    "KITTY_WINDOW_ID",
    "KITTY_PID",
    "KITTY_PUBLIC_KEY",
    "KITTY_INSTALLATION_DIR",
    "WT_SESSION",
];

fn est_executable(p: &Path) -> bool {
    fs::metadata(p)
        .map(|m| m.is_file() && (m.permissions().mode() & 0o111) != 0)
        .unwrap_or(false)
}

fn shell_valide(choix: &str) -> String {
    let candidats: &[&str] = match choix {
        "fish" => &["/usr/bin/fish", "/bin/fish"],
        "zsh" => &["/usr/bin/zsh", "/bin/zsh"],
        "bash" => &["/usr/bin/bash", "/bin/bash"],
        _ => &[],
    };
    for c in candidats {
        if est_executable(Path::new(c)) {
            return (*c).to_string();
        }
    }
    if let Ok(sh) = std::env::var("SHELL") {
        let p = Path::new(&sh);
        if p.is_absolute() && est_executable(p) {
            return sh;
        }
    }
    for repli in ["/bin/bash", "/usr/bin/bash", "/bin/sh"] {
        if est_executable(Path::new(repli)) {
            return repli.to_string();
        }
    }
    "/bin/sh".to_string()
}

fn dossier_valide(cwd: Option<&str>) -> String {
    if let Some(d) = cwd
        && let Ok(p) = fs::canonicalize(d)
        && p.is_dir()
    {
        return p.to_string_lossy().into_owned();
    }
    home_dir().to_string_lossy().into_owned()
}

fn env_enfant() -> Vec<String> {
    let mut env: Vec<String> = std::env::vars()
        .filter(|(k, _)| !ENV_A_NETTOYER.contains(&k.as_str()))
        .map(|(k, v)| format!("{k}={v}"))
        .collect();
    env.push("TERM=xterm-256color".into());
    env.push("COLORTERM=truecolor".into());
    env.push("TERM_PROGRAM=basti-term".into());
    env
}

fn decoder_file_uri(uri: &str) -> Option<String> {
    let reste = uri.strip_prefix("file://")?;
    let chemin_brut = match reste.find('/') {
        Some(idx) => &reste[idx..],
        None => return None,
    };
    let mut bytes = Vec::with_capacity(chemin_brut.len());
    let raw = chemin_brut.as_bytes();
    let mut i = 0;
    while i < raw.len() {
        if raw[i] == b'%'
            && i + 2 < raw.len()
            && let Ok(hex) = std::str::from_utf8(&raw[i + 1..i + 3])
            && let Ok(val) = u8::from_str_radix(hex, 16)
        {
            bytes.push(val);
            i += 3;
            continue;
        }
        bytes.push(raw[i]);
        i += 1;
    }
    String::from_utf8(bytes).ok()
}

fn est_url_sure(uri: &str) -> bool {
    (uri.starts_with("https://") || uri.starts_with("http://"))
        && !uri.chars().any(char::is_whitespace)
}

#[derive(Clone)]
pub struct TerminalPane {
    pub widget: gtk4::Box,
    pub vte: vte4::Terminal,
    overlay: gtk4::Overlay,
    split_bar: gtk4::Box,
    split_dot: gtk4::Label,
    split_title: gtk4::Label,
    config: ConfigStore,
    theme: ThemeManager,
    child_pid: Rc<Cell<i32>>,
}

pub struct PaneCallbacks {
    pub on_focus: Rc<dyn Fn(TerminalPane)>,
    pub on_exit: Rc<dyn Fn(TerminalPane)>,
    pub on_title: Rc<dyn Fn()>,
    pub on_action: Rc<dyn Fn(&str, TerminalPane)>,
}

impl TerminalPane {
    pub fn new(
        config: ConfigStore,
        theme: ThemeManager,
        cwd: Option<&str>,
        command: Option<&[String]>,
        hold: bool,
        cbs: PaneCallbacks,
    ) -> Self {
        let widget = gtk4::Box::new(gtk4::Orientation::Vertical, 0);
        widget.set_hexpand(true);
        widget.set_vexpand(true);
        widget.set_size_request(1, 1);
        widget.add_css_class("basti-pane");

        let vte = vte4::Terminal::new();
        vte.set_hexpand(true);
        vte.set_vexpand(true);
        vte.set_size_request(1, 1);
        vte.set_scroll_on_output(false);
        vte.set_scroll_on_keystroke(true);
        vte.set_enable_sixel(true);
        vte.set_allow_hyperlink(true);
        vte.set_mouse_autohide(true);
        vte.set_clear_background(true);
        vte.set_bold_is_bright(false);

        let scroll = gtk4::ScrolledWindow::new();
        scroll.set_hexpand(true);
        scroll.set_vexpand(true);
        scroll.set_min_content_width(1);
        scroll.set_min_content_height(1);
        scroll.set_propagate_natural_width(false);
        scroll.set_propagate_natural_height(false);
        scroll.set_policy(gtk4::PolicyType::Never, gtk4::PolicyType::Automatic);
        scroll.set_kinetic_scrolling(true);
        scroll.set_overlay_scrolling(true);
        scroll.set_child(Some(&vte));

        // Mini-barre de split (visible uniquement quand l'onglet est divisé) : titre + split + fermer CE panneau
        let split_bar = gtk4::Box::new(gtk4::Orientation::Horizontal, 4);
        split_bar.add_css_class("basti-pane-bar");
        split_bar.set_visible(false);

        let split_dot = gtk4::Label::new(Some("●"));
        split_dot.add_css_class("basti-pane-dot");
        split_bar.append(&split_dot);

        let split_title = gtk4::Label::new(Some("Terminal"));
        split_title.set_xalign(0.0);
        split_title.set_hexpand(true);
        split_title.set_ellipsize(pango::EllipsizeMode::End);
        split_title.add_css_class("basti-pane-title");
        split_bar.append(&split_title);

        let btn_sv = gtk4::Button::from_icon_name("view-dual-symbolic");
        btn_sv.add_css_class("basti-pane-btn");
        btn_sv.set_tooltip_text(Some("Diviser gauche / droite"));
        split_bar.append(&btn_sv);

        let btn_sh = gtk4::Button::from_icon_name("object-flip-vertical-symbolic");
        btn_sh.add_css_class("basti-pane-btn");
        btn_sh.set_tooltip_text(Some("Diviser haut / bas"));
        split_bar.append(&btn_sh);

        let btn_close = gtk4::Button::from_icon_name("window-close-symbolic");
        btn_close.add_css_class("basti-pane-btn");
        btn_close.add_css_class("close");
        btn_close.set_tooltip_text(Some("Fermer ce panneau"));
        split_bar.append(&btn_close);

        widget.append(&split_bar);

        let overlay = gtk4::Overlay::new();
        overlay.set_hexpand(true);
        overlay.set_vexpand(true);
        overlay.set_child(Some(&scroll));
        let trail = create_cursor_trail(&vte, config.clone(), theme.clone());
        overlay.add_overlay(&trail);
        widget.append(&overlay);

        let pane = Self {
            widget,
            vte,
            overlay,
            split_bar,
            split_dot,
            split_title,
            config,
            theme,
            child_pid: Rc::new(Cell::new(-1)),
        };

        // Cliquer sur la mini-barre donne le focus à ce panneau
        let bar_click = gtk4::GestureClick::new();
        let p_bar = pane.clone();
        bar_click.connect_pressed(move |_, _, _, _| p_bar.focus());
        pane.split_bar.add_controller(bar_click);

        {
            let p = pane.clone();
            let act = cbs.on_action.clone();
            btn_sv.connect_clicked(move |_| act("vsplit", p.clone()));
        }
        {
            let p = pane.clone();
            let act = cbs.on_action.clone();
            btn_sh.connect_clicked(move |_| act("hsplit", p.clone()));
        }
        {
            let p = pane.clone();
            let act = cbs.on_action.clone();
            btn_close.connect_clicked(move |_| act("close_pane", p.clone()));
        }

        pane.setup_inputs(cbs.on_action.clone());
        pane.apply_config();
        pane.apply_theme();

        let p_focus = pane.clone();
        let on_focus = cbs.on_focus;
        let focus_ctrl = gtk4::EventControllerFocus::new();
        focus_ctrl.connect_enter(move |_| on_focus(p_focus.clone()));
        pane.vte.add_controller(focus_ctrl);

        let p_exit = pane.clone();
        let on_exit = cbs.on_exit;
        pane.vte.connect_child_exited(move |_, _| {
            if !hold {
                on_exit(p_exit.clone());
            }
        });

        let on_t1 = cbs.on_title.clone();
        pane.vte.connect_window_title_changed(move |_| on_t1());
        let on_t2 = cbs.on_title;
        pane.vte.connect_current_directory_uri_changed(move |_| on_t2());

        // Copier automatiquement à la sélection si l'option est active
        let p_sel = pane.clone();
        pane.vte.connect_selection_changed(move |t| {
            if p_sel.config.snapshot().copy_on_select && t.has_selection() {
                t.copy_clipboard_format(vte4::Format::Text);
            }
        });

        pane.spawn(cwd, command);
        pane
    }

    pub fn set_split_state(&self, in_split: bool, active: bool) {
        self.widget.remove_css_class("split-active");
        self.widget.remove_css_class("split-inactive");
        self.split_bar.set_visible(in_split);
        if active {
            self.split_dot.add_css_class("active");
        } else {
            self.split_dot.remove_css_class("active");
        }
        if in_split {
            self.widget
                .add_css_class(if active { "split-active" } else { "split-inactive" });
        }
    }

    pub fn set_split_label(&self, label: &str) {
        if self.split_title.text().as_str() != label {
            self.split_title.set_label(label);
        }
    }

    pub fn terminate(&self) {
        let pid = self.child_pid.get();
        if pid > 0 {
            // Envoie SIGHUP au groupe du shell de ce panneau pour le fermer proprement sans toucher aux autres
            unsafe {
                libc::kill(-pid, libc::SIGHUP);
            }
            self.child_pid.set(-1);
        }
    }

    pub fn apply_config(&self) {
        let cfg = self.config.snapshot();
        let desc = pango::FontDescription::from_string(&format!("{} {}", cfg.police, cfg.taille_police));
        self.vte.set_font(Some(&desc));
        self.vte.set_cell_height_scale(cfg.interligne);

        let pad = cfg.padding;
        self.overlay.set_margin_top(pad);
        self.overlay.set_margin_bottom(pad);
        self.overlay.set_margin_start(pad);
        self.overlay.set_margin_end(pad);

        let shape = match cfg.curseur_forme.as_str() {
            "block" => vte4::CursorShape::Block,
            "underline" => vte4::CursorShape::Underline,
            _ => vte4::CursorShape::Ibeam,
        };
        self.vte.set_cursor_shape(shape);
        self.vte.set_cursor_blink_mode(if cfg.curseur_clignote {
            vte4::CursorBlinkMode::On
        } else {
            vte4::CursorBlinkMode::Off
        });
        self.vte.set_bold_is_bright(cfg.bold_is_bright);
        self.vte.set_scroll_on_keystroke(cfg.scroll_on_keystroke);
        self.vte.set_scroll_on_output(cfg.scroll_on_output);
        self.vte.set_scrollback_lines(cfg.scrollback as _);
        self.vte.set_audible_bell(false);
    }

    pub fn apply_theme(&self) {
        let (bg, fg, cursor, sel, ansi) = self.theme.terminal_colors();
        let refs: Vec<&gdk::RGBA> = ansi.iter().collect();
        self.vte.set_colors(Some(&fg), Some(&bg), &refs);
        self.vte.set_color_cursor(Some(&cursor));
        self.vte.set_color_highlight(Some(&sel));
    }

    pub fn focus(&self) {
        self.vte.grab_focus();
    }

    pub fn copy(&self) {
        self.vte.copy_clipboard_format(vte4::Format::Text);
    }

    pub fn paste(&self) {
        self.vte.paste_clipboard();
    }

    pub fn adjust_zoom(&self, delta: f64) {
        let next = ((self.vte.font_scale() + delta) * 100.0).round() / 100.0;
        self.vte.set_font_scale(next.clamp(0.5, 3.0));
    }

    pub fn current_cwd(&self) -> String {
        if let Some(uri) = self.vte.current_directory_uri()
            && let Some(path) = decoder_file_uri(&uri)
            && !path.is_empty()
        {
            return path;
        }
        let pid = self.child_pid.get();
        if pid > 0
            && let Ok(link) = fs::read_link(format!("/proc/{pid}/cwd"))
        {
            return link.to_string_lossy().into_owned();
        }
        home_dir().to_string_lossy().into_owned()
    }

    pub fn active_process(&self) -> (String, String) {
        let mut pid = -1;
        if let Some(pty) = self.vte.pty() {
            let fg = unsafe { libc::tcgetpgrp(pty.fd().as_raw_fd()) };
            if fg > 0 {
                pid = fg;
            }
        }
        if pid <= 0 {
            pid = self.child_pid.get();
        }
        if pid > 0 {
            let comm = fs::read_to_string(format!("/proc/{pid}/comm"))
                .map(|s| s.trim().to_string())
                .unwrap_or_default();
            let cmdline = fs::read(format!("/proc/{pid}/cmdline"))
                .map(|b| String::from_utf8_lossy(&b).into_owned())
                .unwrap_or_default();
            return (comm, cmdline);
        }
        (String::new(), String::new())
    }

    pub fn search(&self, pattern: &str, backward: bool) {
        if pattern.is_empty() {
            self.vte.search_set_regex(None, 0);
            return;
        }
        let escaped = glib::Regex::escape_string(pattern);
        let flags: u32 = 0x0000_0400 | 0x0000_0008; // PCRE2_MULTILINE | PCRE2_CASELESS
        if let Ok(regex) = vte4::Regex::for_search(&escaped, flags) {
            self.vte.search_set_regex(Some(&regex), 0);
            self.vte.search_set_wrap_around(true);
            if backward {
                self.vte.search_find_previous();
            } else {
                self.vte.search_find_next();
            }
        }
    }

    fn spawn(&self, cwd: Option<&str>, command: Option<&[String]>) {
        let dir = dossier_valide(cwd);
        let shell_pref = self.config.snapshot().shell;
        let argv_owned: Vec<String> = match command {
            Some(c) if !c.is_empty() => c.to_vec(),
            _ => vec![shell_valide(&shell_pref)],
        };
        let argv_refs: Vec<&str> = argv_owned.iter().map(String::as_str).collect();
        let env_owned = env_enfant();
        let env_refs: Vec<&str> = env_owned.iter().map(String::as_str).collect();

        let pid_cell = self.child_pid.clone();
        let widget = self.widget.clone();
        self.vte.spawn_async(
            vte4::PtyFlags::DEFAULT,
            Some(&dir),
            &argv_refs,
            &env_refs,
            glib::SpawnFlags::SEARCH_PATH,
            || {},
            -1,
            gio::Cancellable::NONE,
            move |res| match res {
                Ok(pid) => pid_cell.set(pid.0),
                Err(err) => {
                    let lbl = gtk4::Label::new(Some(&format!(
                        "Impossible de démarrer le shell : {err}"
                    )));
                    lbl.set_xalign(0.0);
                    lbl.set_wrap(true);
                    lbl.add_css_class("basti-error-bar");
                    widget.prepend(&lbl);
                }
            },
        );
    }

    fn setup_inputs(&self, on_action: Rc<dyn Fn(&str, TerminalPane)>) {
        // Clavier CAPTURE : Ctrl+C/V intelligent + zoom AZERTY/pavé num
        let key_ctrl = gtk4::EventControllerKey::new();
        key_ctrl.set_propagation_phase(gtk4::PropagationPhase::Capture);
        let p_key = self.clone();
        key_ctrl.connect_key_pressed(move |_, keyval, _, state| {
            let ctrl = state.contains(gdk::ModifierType::CONTROL_MASK);
            let shift = state.contains(gdk::ModifierType::SHIFT_MASK);
            let alt = state.contains(gdk::ModifierType::ALT_MASK);

            if ctrl && !alt {
                if shift && matches!(keyval, gdk::Key::C | gdk::Key::c) {
                    p_key.copy();
                    return glib::Propagation::Stop;
                }
                if shift && matches!(keyval, gdk::Key::V | gdk::Key::v) {
                    p_key.paste();
                    return glib::Propagation::Stop;
                }
                if !shift && keyval == gdk::Key::Insert {
                    p_key.copy();
                    return glib::Propagation::Stop;
                }
                if !shift && p_key.config.snapshot().ctrl_cv_intelligent {
                    if matches!(keyval, gdk::Key::c | gdk::Key::C) && p_key.vte.has_selection() {
                        p_key.copy();
                        p_key.vte.unselect_all();
                        return glib::Propagation::Stop;
                    }
                    if matches!(keyval, gdk::Key::v | gdk::Key::V) {
                        p_key.paste();
                        return glib::Propagation::Stop;
                    }
                }
                if matches!(keyval, gdk::Key::plus | gdk::Key::equal | gdk::Key::KP_Add) {
                    p_key.adjust_zoom(0.1);
                    return glib::Propagation::Stop;
                }
                if matches!(keyval, gdk::Key::minus | gdk::Key::KP_Subtract) {
                    p_key.adjust_zoom(-0.1);
                    return glib::Propagation::Stop;
                }
                if matches!(keyval, gdk::Key::_0 | gdk::Key::agrave | gdk::Key::KP_0) {
                    p_key.vte.set_font_scale(1.0);
                    return glib::Propagation::Stop;
                }
            }
            if shift && !ctrl && !alt && keyval == gdk::Key::Insert {
                p_key.paste();
                return glib::Propagation::Stop;
            }
            glib::Propagation::Proceed
        });
        self.vte.add_controller(key_ctrl);

        // Ctrl + molette zoom
        let scroll_ctrl = gtk4::EventControllerScroll::new(gtk4::EventControllerScrollFlags::VERTICAL);
        scroll_ctrl.set_propagation_phase(gtk4::PropagationPhase::Capture);
        let p_scroll = self.clone();
        scroll_ctrl.connect_scroll(move |ctrl, _dx, dy| {
            if ctrl
                .current_event_state()
                .contains(gdk::ModifierType::CONTROL_MASK)
            {
                p_scroll.adjust_zoom(if dy > 0.0 { -0.1 } else { 0.1 });
                return glib::Propagation::Stop;
            }
            glib::Propagation::Proceed
        });
        self.vte.add_controller(scroll_ctrl);

        // Pinch-to-zoom natif tactile / pavé tactile
        let zoom_ctrl = gtk4::GestureZoom::new();
        zoom_ctrl.set_propagation_phase(gtk4::PropagationPhase::Capture);
        let zoom_base = Rc::new(Cell::new(1.0f64));
        let vte_b = self.vte.clone();
        let zb_b = zoom_base.clone();
        zoom_ctrl.connect_begin(move |_, _| zb_b.set(vte_b.font_scale()));
        let vte_s = self.vte.clone();
        zoom_ctrl.connect_scale_changed(move |_, scale| {
            vte_s.set_font_scale((zoom_base.get() * scale).clamp(0.5, 3.0));
        });
        self.vte.add_controller(zoom_ctrl);

        // Ctrl+clic lien OSC 8 sûr (http/https uniquement)
        let link_clic = gtk4::GestureClick::new();
        link_clic.set_button(1);
        let vte_link = self.vte.clone();
        link_clic.connect_pressed(move |g, _, x, y| {
            if !g
                .current_event_state()
                .contains(gdk::ModifierType::CONTROL_MASK)
            {
                return;
            }
            if let Some(uri) = vte_link.check_hyperlink_at(x, y)
                && est_url_sure(&uri)
            {
                let _ = Command::new("xdg-open").arg("--").arg(uri.as_str()).spawn();
            }
        });
        self.vte.add_controller(link_clic);

        // Menu clic droit
        let rclic = gtk4::GestureClick::new();
        rclic.set_button(3);
        let p_menu = self.clone();
        rclic.connect_pressed(move |_, _, x, y| {
            p_menu.show_context_menu(x, y, on_action.clone());
        });
        self.vte.add_controller(rclic);
    }

    fn show_context_menu(&self, x: f64, y: f64, on_action: Rc<dyn Fn(&str, TerminalPane)>) {
        let menu = gio::Menu::new();
        let s1 = gio::Menu::new();
        s1.append(Some("Copier"), Some("pane.copy"));
        s1.append(Some("Coller"), Some("pane.paste"));
        menu.append_section(None, &s1);

        let s2 = gio::Menu::new();
        s2.append(Some("Diviser gauche / droite"), Some("pane.vsplit"));
        s2.append(Some("Diviser haut / bas"), Some("pane.hsplit"));
        s2.append(Some("Fermer ce panneau"), Some("pane.close_pane"));
        s2.append(Some("Rechercher…"), Some("pane.search"));
        menu.append_section(None, &s2);

        let s3 = gio::Menu::new();
        s3.append(Some("Options…"), Some("pane.options"));
        menu.append_section(None, &s3);

        let group = gio::SimpleActionGroup::new();
        let add_act = |name: &'static str, f: Box<dyn Fn()>| {
            let act = gio::SimpleAction::new(name, None);
            act.connect_activate(move |_, _| f());
            group.add_action(&act);
        };
        let p = self.clone();
        add_act("copy", Box::new(move || p.copy()));
        let p = self.clone();
        add_act("paste", Box::new(move || p.paste()));
        for name in ["vsplit", "hsplit", "close_pane", "search", "options"] {
            let p = self.clone();
            let cb = on_action.clone();
            add_act(name, Box::new(move || cb(name, p.clone())));
        }
        self.widget.insert_action_group("pane", Some(&group));

        let pop = gtk4::PopoverMenu::from_model(Some(&menu));
        pop.set_parent(&self.vte);
        pop.set_has_arrow(false);
        pop.set_pointing_to(Some(&gdk::Rectangle::new(x as i32, y as i32, 1, 1)));
        pop.connect_closed(|p| p.unparent());
        pop.popup();
    }
}

pub fn pane_ptr_eq(a: &TerminalPane, b: &TerminalPane) -> bool {
    a.widget == b.widget
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_decoder_uri_et_url_sure() {
        assert_eq!(
            decoder_file_uri("file://host/home/user/Mon%20Dossier"),
            Some("/home/user/Mon Dossier".into())
        );
        assert!(est_url_sure("https://example.com/a?b=1"));
        assert!(!est_url_sure("javascript:alert(1)"));
        assert!(!est_url_sure("file:///etc/passwd"));
    }
}
