//! Terminal (basti-term) — émulateur GTK4/libadwaita/VTE4 natif en Rust, raccord avec basti-shell.

mod config;
mod icons;
mod options_panel;
mod tab_session;
mod terminal;
mod theme;
mod trail;

use gtk4::gdk;
use gtk4::gio::{self, prelude::*};
use gtk4::glib;
use gtk4::prelude::*;
use libadwaita as adw;
use libadwaita::prelude::*;
use std::cell::{Cell, RefCell};
use std::collections::HashMap;
use std::rc::Rc;

use config::ConfigStore;
use icons::icone_pour_app;
use options_panel::build_options_panel;
use tab_session::TabSession;
use terminal::TerminalPane;
use theme::ThemeManager;

#[derive(Debug, Default, PartialEq)]
struct CliArgs {
    cwd: Option<String>,
    command: Option<Vec<String>>,
    hold: bool,
    mini: bool,
    title: Option<String>,
}

fn parse_args(argv: &[String]) -> CliArgs {
    let mut out = CliArgs::default();
    let mut i = 0;
    while i < argv.len() {
        let a = argv[i].as_str();
        if a == "--" || a == "-e" {
            let rest = argv[i + 1..].to_vec();
            if !rest.is_empty() {
                out.command = Some(rest);
            }
            break;
        }
        if matches!(a, "-d" | "--directory" | "--working-directory" | "--workdir") && i + 1 < argv.len() {
            out.cwd = Some(argv[i + 1].clone());
            i += 2;
            continue;
        }
        if let Some(val) = a
            .strip_prefix("--directory=")
            .or_else(|| a.strip_prefix("--working-directory="))
            .or_else(|| a.strip_prefix("--workdir="))
        {
            out.cwd = Some(val.to_string());
            i += 1;
            continue;
        }
        if a == "--hold" {
            out.hold = true;
            i += 1;
            continue;
        }
        if a == "--mini" {
            out.mini = true;
            i += 1;
            continue;
        }
        if a == "--title" && i + 1 < argv.len() {
            out.title = Some(argv[i + 1].clone());
            i += 2;
            continue;
        }
        if let Some(val) = a.strip_prefix("--title=") {
            out.title = Some(val.to_string());
            i += 1;
            continue;
        }
        i += 1;
    }
    out
}

#[derive(Clone)]
struct WindowState {
    window: adw::ApplicationWindow,
    root: gtk4::Box,
    tab_handle: gtk4::WindowHandle,
    tab_bar: adw::TabBar,
    config: ConfigStore,
    theme: ThemeManager,
    tab_view: adw::TabView,
    options_popover: Rc<RefCell<Option<gtk4::Popover>>>,
    btn_options: gtk4::Button,
    search_revealer: gtk4::Revealer,
    search_entry: gtk4::Entry,
    btn_search: gtk4::Button,
    sessions: Rc<RefCell<HashMap<usize, TabSession>>>,
    icon_keys: Rc<RefCell<HashMap<usize, String>>>,
    close_confirmed: Rc<Cell<bool>>,
}

impl WindowState {
    fn open(app: &adw::Application, config: ConfigStore, theme: ThemeManager, args: CliArgs) {
        let window = adw::ApplicationWindow::new(app);
        if args.mini {
            window.set_default_size(680, 400);
        } else {
            window.set_default_size(980, 620);
        }
        window.set_size_request(280, 200);
        window.set_title(Some(args.title.as_deref().unwrap_or("Terminal")));
        window.add_css_class("basti-term");

        let root = gtk4::Box::new(gtk4::Orientation::Vertical, 0);
        window.set_content(Some(&root));

        let tab_view = adw::TabView::new();
        tab_view.set_hexpand(true);
        tab_view.set_vexpand(true);
        tab_view.set_size_request(1, 1);

        // Barre d'onglets native AdwTabBar : drag-and-drop fluide + bouton "+" à GAUCHE
        let handle = gtk4::WindowHandle::new();
        let tab_bar = adw::TabBar::new();
        tab_bar.set_view(Some(&tab_view));
        tab_bar.set_autohide(false);
        tab_bar.set_expand_tabs(false);
        tab_bar.set_inverted(false);
        handle.set_child(Some(&tab_bar));
        root.append(&handle);

        let btn_plus = gtk4::Button::from_icon_name("list-add-symbolic");
        btn_plus.add_css_class("basti-icon-btn");
        btn_plus.set_tooltip_text(Some("Nouvel onglet (Ctrl+Shift+T)"));
        tab_bar.set_start_action_widget(Some(&btn_plus));

        let end_box = gtk4::Box::new(gtk4::Orientation::Horizontal, 3);
        let btn_search = gtk4::Button::from_icon_name("system-search-symbolic");
        btn_search.add_css_class("basti-icon-btn");
        btn_search.set_tooltip_text(Some("Rechercher (Ctrl+Shift+F)"));
        end_box.append(&btn_search);

        let btn_split = gtk4::Button::from_icon_name("view-dual-symbolic");
        btn_split.add_css_class("basti-icon-btn");
        btn_split.set_tooltip_text(Some("Diviser la vue (Ctrl+Shift+E / O)"));
        end_box.append(&btn_split);

        let btn_options = gtk4::Button::from_icon_name("emblem-system-symbolic");
        btn_options.add_css_class("basti-icon-btn");
        btn_options.set_tooltip_text(Some("Options (Ctrl+,)"));
        end_box.append(&btn_options);

        let controls = gtk4::WindowControls::new(gtk4::PackType::End);
        end_box.append(&controls);
        tab_bar.set_end_action_widget(Some(&end_box));

        // Barre de recherche escamotable
        let search_revealer = gtk4::Revealer::new();
        search_revealer.set_transition_type(gtk4::RevealerTransitionType::SlideDown);
        search_revealer.set_transition_duration(150);
        let search_box = gtk4::Box::new(gtk4::Orientation::Horizontal, 6);
        search_box.add_css_class("basti-searchbar");
        let search_entry = gtk4::Entry::new();
        search_entry.set_hexpand(true);
        search_entry.set_placeholder_text(Some("Rechercher dans le terminal…"));
        let btn_prev = gtk4::Button::from_icon_name("go-up-symbolic");
        btn_prev.add_css_class("basti-icon-btn");
        let btn_next = gtk4::Button::from_icon_name("go-down-symbolic");
        btn_next.add_css_class("basti-icon-btn");
        let btn_close_s = gtk4::Button::from_icon_name("window-close-symbolic");
        btn_close_s.add_css_class("basti-icon-btn");
        search_box.append(&search_entry);
        search_box.append(&btn_prev);
        search_box.append(&btn_next);
        search_box.append(&btn_close_s);
        search_revealer.set_child(Some(&search_box));
        root.append(&search_revealer);

        // Corps : TabView occupe 100 % de la fenêtre (Options s'ouvre en Popover flottant : 0 px réservé)
        root.append(&tab_view);

        let st = WindowState {
            window: window.clone(),
            root: root.clone(),
            tab_handle: handle,
            tab_bar,
            config: config.clone(),
            theme: theme.clone(),
            tab_view: tab_view.clone(),
            options_popover: Rc::new(RefCell::new(None)),
            btn_options: btn_options.clone(),
            search_revealer: search_revealer.clone(),
            search_entry: search_entry.clone(),
            btn_search: btn_search.clone(),
            sessions: Rc::new(RefCell::new(HashMap::new())),
            icon_keys: Rc::new(RefCell::new(HashMap::new())),
            close_confirmed: Rc::new(Cell::new(false)),
        };
        st.apply_tab_bar_position();

        // Signaux UI
        let s = st.clone();
        btn_plus.connect_clicked(move |_| s.new_tab_cwd());

        let s = st.clone();
        btn_search.connect_clicked(move |_| s.toggle_search(None));

        let s = st.clone();
        btn_split.connect_clicked(move |b| s.open_split_menu(b));

        let s = st.clone();
        btn_options.connect_clicked(move |_| s.toggle_options(None));

        // Recherche
        let s = st.clone();
        search_entry.connect_changed(move |_| s.do_search(true));
        let s = st.clone();
        search_entry.connect_activate(move |_| s.do_search(true));
        let s = st.clone();
        btn_prev.connect_clicked(move |_| s.do_search(true));
        let s = st.clone();
        btn_next.connect_clicked(move |_| s.do_search(false));
        let s = st.clone();
        btn_close_s.connect_clicked(move |_| s.toggle_search(Some(false)));
        let s_key = gtk4::EventControllerKey::new();
        let s = st.clone();
        s_key.connect_key_pressed(move |_, k, _, _| {
            if k == gdk::Key::Escape {
                s.toggle_search(Some(false));
                return glib::Propagation::Stop;
            }
            glib::Propagation::Proceed
        });
        search_entry.add_controller(s_key);

        // Changement / réordonnancement / fermeture d'onglet dans AdwTabView
        let s = st.clone();
        tab_view.connect_selected_page_notify(move |_| {
            s.focus_active();
            s.refresh_titles();
        });
        let s = st.clone();
        tab_view.connect_page_reordered(move |_, _, _| s.refresh_titles());
        let s = st.clone();
        tab_view.connect_close_page(move |tv, page| {
            let key = page.child().as_ptr() as usize;
            s.icon_keys.borrow_mut().remove(&key);
            if let Some(sess) = s.sessions.borrow_mut().remove(&key) {
                sess.terminate_all();
            }
            tv.close_page_finish(page, true);
            if tv.n_pages() == 0 {
                s.window.close();
            } else {
                s.refresh_titles();
            }
            glib::Propagation::Stop
        });

        // Raccourcis clavier globaux fenêtre
        let key_ctrl = gtk4::EventControllerKey::new();
        key_ctrl.set_propagation_phase(gtk4::PropagationPhase::Capture);
        let s = st.clone();
        key_ctrl.connect_key_pressed(move |_, keyval, _, state| s.on_window_key(keyval, state));
        window.add_controller(key_ctrl);

        // Abonnements config / thème + nettoyage propre à la fermeture
        let s_cfg = st.clone();
        let cfg_id = config.subscribe(move |_| {
            let list: Vec<TabSession> = s_cfg.sessions.borrow().values().cloned().collect();
            for sess in list {
                sess.apply_config();
            }
            s_cfg.apply_tab_bar_position();
            s_cfg.refresh_titles();
        });

        let s_th = st.clone();
        let th_id = theme.subscribe(move || {
            let list: Vec<TabSession> = s_th.sessions.borrow().values().cloned().collect();
            for sess in list {
                sess.apply_theme();
            }
            s_th.icon_keys.borrow_mut().clear();
            s_th.refresh_titles();
        });

        let s_tick = st.clone();
        let timer_id = Rc::new(RefCell::new(Some(glib::timeout_add_seconds_local(1, move || {
            if s_tick.window.is_active() {
                s_tick.refresh_titles();
            }
            glib::ControlFlow::Continue
        }))));

        let s_act = st.clone();
        window.connect_is_active_notify(move |w| {
            if w.is_active() {
                s_act.refresh_titles();
            }
        });

        let s_close = st.clone();
        let timer_close = timer_id.clone();
        window.connect_close_request(move |win| {
            if !s_close.close_confirmed.get()
                && s_close.config.snapshot().confirmation_fermeture
                && s_close.tab_view.n_pages() > 0
            {
                let dlg = adw::AlertDialog::new(
                    Some("Fermer Terminal ?"),
                    Some(&format!("{} onglet(s) ouvert(s).", s_close.tab_view.n_pages())),
                );
                dlg.add_response("cancel", "Annuler");
                dlg.add_response("close", "Fermer");
                dlg.set_response_appearance("close", adw::ResponseAppearance::Destructive);
                let sc = s_close.clone();
                let tc = timer_close.clone();
                dlg.connect_response(None, move |_, resp| {
                    if resp == "close" {
                        sc.close_confirmed.set(true);
                        if let Some(tid) = tc.borrow_mut().take() {
                            tid.remove();
                        }
                        sc.config.unsubscribe(cfg_id);
                        sc.theme.unsubscribe(th_id);
                        sc.window.destroy();
                    }
                });
                dlg.present(Some(win));
                return glib::Propagation::Stop;
            }
            if let Some(tid) = timer_close.borrow_mut().take() {
                tid.remove();
            }
            s_close.config.unsubscribe(cfg_id);
            s_close.theme.unsubscribe(th_id);
            glib::Propagation::Proceed
        });

        st.new_tab(args.cwd.as_deref(), args.command.as_deref(), args.hold);
        window.present();
    }

    fn current_session(&self) -> Option<TabSession> {
        let page = self.tab_view.selected_page()?;
        let key = page.child().as_ptr() as usize;
        self.sessions.borrow().get(&key).cloned()
    }

    fn focus_active(&self) {
        if let Some(sess) = self.current_session() {
            sess.active_pane().focus();
        }
    }

    fn new_tab_cwd(&self) {
        let cwd = self.current_session().map(|s| s.active_pane().current_cwd());
        self.new_tab(cwd.as_deref(), None, false);
    }

    fn new_tab(&self, cwd: Option<&str>, command: Option<&[String]>, hold: bool) {
        let s_upd = self.clone();
        let s_emp = self.clone();
        let s_act = self.clone();

        let sess = TabSession::new(
            self.config.clone(),
            self.theme.clone(),
            cwd,
            command,
            hold,
            Rc::new(move || s_upd.refresh_titles()),
            Rc::new(move |empty_sess| s_emp.close_session(&empty_sess)),
            Rc::new(move |act, pane| s_act.handle_pane_action(act, pane)),
        );

        let key = sess.container.as_ptr() as usize;
        self.sessions.borrow_mut().insert(key, sess.clone());
        let page = self.tab_view.append(&sess.container);
        page.set_title("Terminal");
        self.tab_view.set_selected_page(&page);
        sess.active_pane().focus();
        self.refresh_titles();
    }

    fn close_session(&self, sess: &TabSession) {
        let key = sess.container.as_ptr() as usize;
        self.sessions.borrow_mut().remove(&key);
        let n = self.tab_view.n_pages();
        for i in 0..n {
            let page = self.tab_view.nth_page(i);
            if page.child() == sess.container {
                self.tab_view.close_page(&page);
                return;
            }
        }
    }

    fn handle_pane_action(&self, action: &str, pane: TerminalPane) {
        match action {
            "vsplit" => {
                if let Some(s) = self.current_session() {
                    s.split_pane(Some(pane), gtk4::Orientation::Horizontal);
                }
            }
            "hsplit" => {
                if let Some(s) = self.current_session() {
                    s.split_pane(Some(pane), gtk4::Orientation::Vertical);
                }
            }
            "close_pane" => {
                if let Some(s) = self.current_session() {
                    s.close_pane(Some(pane));
                }
            }
            "search" => self.toggle_search(Some(true)),
            "options" => self.toggle_options(Some(true)),
            _ => {}
        }
    }

    fn open_split_menu(&self, btn: &gtk4::Button) {
        let pop = gtk4::Popover::new();
        pop.set_parent(btn);
        let bx = gtk4::Box::new(gtk4::Orientation::Vertical, 4);
        let items: &[(&str, &str)] = &[
            ("Diviser gauche / droite   (Ctrl+Shift+E)", "vsplit"),
            ("Diviser haut / bas        (Ctrl+Shift+O)", "hsplit"),
            ("Fermer le panneau actif   (Ctrl+Shift+W)", "close"),
        ];
        for &(label, act) in items {
            let b = gtk4::Button::with_label(label);
            b.add_css_class("basti-pill");
            let s = self.clone();
            let p = pop.clone();
            b.connect_clicked(move |_| {
                p.popdown();
                match act {
                    "vsplit" => {
                        if let Some(sess) = s.current_session() {
                            sess.split_pane(None, gtk4::Orientation::Horizontal);
                        }
                    }
                    "hsplit" => {
                        if let Some(sess) = s.current_session() {
                            sess.split_pane(None, gtk4::Orientation::Vertical);
                        }
                    }
                    _ => s.close_pane_or_tab(),
                }
            });
            bx.append(&b);
        }
        pop.set_child(Some(&bx));
        pop.connect_closed(|p| p.unparent());
        pop.popup();
    }

    fn close_pane_or_tab(&self) {
        if let Some(sess) = self.current_session() {
            if sess.pane_count() > 1 {
                sess.close_pane(None);
            } else if let Some(page) = self.tab_view.selected_page() {
                self.tab_view.close_page(&page);
            }
        }
    }

    fn apply_tab_bar_position(&self) {
        let en_bas = self.config.snapshot().position_onglets == "bas";
        self.tab_bar.set_inverted(en_bas);
        if en_bas {
            self.root
                .reorder_child_after(&self.tab_handle, Some(&self.tab_view));
        } else {
            self.root.reorder_child_after(&self.tab_handle, gtk4::Widget::NONE);
        }
    }

    fn options_is_open(&self) -> bool {
        self.options_popover
            .borrow()
            .as_ref()
            .is_some_and(|p| p.is_visible())
    }

    fn rebuild_options_content(&self, pop: &gtk4::Popover) {
        let s_close = self.clone();
        let s_reset = self.clone();
        let pop_r = pop.clone();
        let panel = build_options_panel(
            self.config.clone(),
            Rc::new(move || s_close.toggle_options(Some(false))),
            Rc::new(move || s_reset.rebuild_options_content(&pop_r)),
        );
        pop.set_child(Some(&panel));
    }

    fn toggle_options(&self, force: Option<bool>) {
        let target = force.unwrap_or(!self.options_is_open());
        if !target {
            if let Some(pop) = self.options_popover.borrow().as_ref() {
                pop.popdown();
            }
            return;
        }
        if self.options_popover.borrow().is_none() {
            let pop = gtk4::Popover::new();
            pop.set_parent(&self.btn_options);
            pop.set_has_arrow(false);
            pop.set_autohide(true);
            self.rebuild_options_content(&pop);
            let s_closed = self.clone();
            pop.connect_closed(move |_| {
                s_closed.btn_options.remove_css_class("toggled");
                s_closed.focus_active();
            });
            *self.options_popover.borrow_mut() = Some(pop);
        }
        if let Some(pop) = self.options_popover.borrow().as_ref() {
            self.btn_options.add_css_class("toggled");
            pop.popup();
        }
    }

    fn toggle_search(&self, force: Option<bool>) {
        let target = force.unwrap_or(!self.search_revealer.reveals_child());
        self.search_revealer.set_reveal_child(target);
        if target {
            self.btn_search.add_css_class("toggled");
            self.search_entry.grab_focus();
        } else {
            self.btn_search.remove_css_class("toggled");
            self.focus_active();
        }
    }

    fn do_search(&self, backward: bool) {
        if let Some(sess) = self.current_session() {
            sess.active_pane().search(&self.search_entry.text(), backward);
        }
    }

    fn rename_active_tab(&self) {
        let Some(sess) = self.current_session() else {
            return;
        };
        let pop = gtk4::Popover::new();
        pop.set_parent(&self.btn_options);
        let bx = gtk4::Box::new(gtk4::Orientation::Horizontal, 6);
        let entry = gtk4::Entry::new();
        entry.set_text(&sess.manual_name());
        entry.set_placeholder_text(Some("Nom onglet (vide = auto)"));
        let ok = gtk4::Button::with_label("OK");
        ok.add_css_class("basti-pill");

        let valider = {
            let s = self.clone();
            let sess = sess.clone();
            let entry = entry.clone();
            let pop = pop.clone();
            Rc::new(move || {
                sess.set_manual_name(entry.text().trim().to_string());
                pop.popdown();
                s.refresh_titles();
                sess.active_pane().focus();
            })
        };
        let v1 = valider.clone();
        entry.connect_activate(move |_| v1());
        ok.connect_clicked(move |_| valider());

        bx.append(&entry);
        bx.append(&ok);
        pop.set_child(Some(&bx));
        pop.connect_closed(|p| p.unparent());
        pop.popup();
        entry.grab_focus();
    }

    fn switch_tab(&self, delta: i32) {
        let n = self.tab_view.n_pages();
        if n <= 1 {
            return;
        }
        let cur = self
            .tab_view
            .selected_page()
            .map(|p| self.tab_view.page_position(&p))
            .unwrap_or(0);
        let next = (cur + delta).rem_euclid(n);
        let page = self.tab_view.nth_page(next);
        self.tab_view.set_selected_page(&page);
    }

    fn on_window_key(&self, keyval: gdk::Key, state: gdk::ModifierType) -> glib::Propagation {
        let ctrl = state.contains(gdk::ModifierType::CONTROL_MASK);
        let shift = state.contains(gdk::ModifierType::SHIFT_MASK);
        let alt = state.contains(gdk::ModifierType::ALT_MASK);

        if keyval == gdk::Key::F11 {
            if self.window.is_fullscreen() {
                self.window.unfullscreen();
            } else {
                self.window.fullscreen();
            }
            return glib::Propagation::Stop;
        }
        if keyval == gdk::Key::Escape && self.options_is_open() {
            self.toggle_options(Some(false));
            return glib::Propagation::Stop;
        }
        if ctrl && !alt && !shift && keyval == gdk::Key::comma {
            self.toggle_options(None);
            return glib::Propagation::Stop;
        }
        if ctrl && shift && !alt {
            match keyval {
                gdk::Key::T | gdk::Key::t => {
                    self.new_tab_cwd();
                    return glib::Propagation::Stop;
                }
                gdk::Key::W | gdk::Key::w => {
                    self.close_pane_or_tab();
                    return glib::Propagation::Stop;
                }
                gdk::Key::F | gdk::Key::f => {
                    self.toggle_search(None);
                    return glib::Propagation::Stop;
                }
                gdk::Key::R | gdk::Key::r => {
                    self.rename_active_tab();
                    return glib::Propagation::Stop;
                }
                gdk::Key::E | gdk::Key::e => {
                    if let Some(s) = self.current_session() {
                        s.split_pane(None, gtk4::Orientation::Horizontal);
                    }
                    return glib::Propagation::Stop;
                }
                gdk::Key::O | gdk::Key::o => {
                    if let Some(s) = self.current_session() {
                        s.split_pane(None, gtk4::Orientation::Vertical);
                    }
                    return glib::Propagation::Stop;
                }
                _ => {}
            }
        }
        if shift && !ctrl && !alt {
            if keyval == gdk::Key::Left {
                self.switch_tab(-1);
                return glib::Propagation::Stop;
            }
            if keyval == gdk::Key::Right {
                self.switch_tab(1);
                return glib::Propagation::Stop;
            }
        }
        if ctrl && !alt {
            if keyval == gdk::Key::Tab {
                self.switch_tab(1);
                return glib::Propagation::Stop;
            }
            if keyval == gdk::Key::ISO_Left_Tab {
                self.switch_tab(-1);
                return glib::Propagation::Stop;
            }
        }
        if alt && !ctrl && !shift {
            if matches!(keyval, gdk::Key::Left | gdk::Key::Up) {
                if let Some(s) = self.current_session() {
                    s.focus_neighbor(-1);
                }
                return glib::Propagation::Stop;
            }
            if matches!(keyval, gdk::Key::Right | gdk::Key::Down) {
                if let Some(s) = self.current_session() {
                    s.focus_neighbor(1);
                }
                return glib::Propagation::Stop;
            }
            let digits = [
                gdk::Key::_1, gdk::Key::_2, gdk::Key::_3, gdk::Key::_4, gdk::Key::_5,
                gdk::Key::_6, gdk::Key::_7, gdk::Key::_8, gdk::Key::_9,
            ];
            if let Some(pos) = digits.iter().position(|&k| k == keyval) {
                if (pos as i32) < self.tab_view.n_pages() {
                    let page = self.tab_view.nth_page(pos as i32);
                    self.tab_view.set_selected_page(&page);
                }
                return glib::Propagation::Stop;
            }
        }
        glib::Propagation::Proceed
    }

    fn refresh_titles(&self) {
        let n = self.tab_view.n_pages();
        let selected = self.tab_view.selected_page();
        let accent = self.theme.accent_hex();
        for i in 0..n {
            let page = self.tab_view.nth_page(i);
            let key = page.child().as_ptr() as usize;
            let sess = self.sessions.borrow().get(&key).cloned();
            if let Some(sess) = sess {
                let (titre, app_key) = sess.title_and_app((i + 1) as usize);
                if page.title().as_str() != titre {
                    page.set_title(&titre);
                }
                match app_key {
                    Some(app) => {
                        let cache_key = format!("{app}:{accent}");
                        let deja = self
                            .icon_keys
                            .borrow()
                            .get(&key)
                            .is_some_and(|k| k == &cache_key);
                        if !deja {
                            let icon = icone_pour_app(&app, &accent);
                            page.set_icon(Some(&icon));
                            self.icon_keys.borrow_mut().insert(key, cache_key);
                        }
                    }
                    None => {
                        if self.icon_keys.borrow_mut().remove(&key).is_some()
                            || page.icon().is_some()
                        {
                            page.set_icon(gio::Icon::NONE);
                        }
                    }
                }
                if selected.as_ref().is_some_and(|sel| sel == &page)
                    && self.window.title().as_deref() != Some(titre.as_str())
                {
                    self.window.set_title(Some(&titre));
                }
            }
        }
    }
}

fn main() -> glib::ExitCode {
    let app = adw::Application::builder()
        .application_id("fr.bastien.BastiTerm")
        .flags(gio::ApplicationFlags::HANDLES_COMMAND_LINE)
        .build();

    let services: Rc<RefCell<Option<(ConfigStore, ThemeManager)>>> = Rc::new(RefCell::new(None));

    app.connect_command_line(move |app, cmdline| {
        adw::StyleManager::default().set_color_scheme(adw::ColorScheme::ForceDark);
        let (cfg, th) = {
            let mut slot = services.borrow_mut();
            if slot.is_none() {
                let c = ConfigStore::load_default();
                let t = ThemeManager::new(c.clone());
                *slot = Some((c, t));
            }
            slot.as_ref().unwrap().clone()
        };

        let argv: Vec<String> = cmdline
            .arguments()
            .into_iter()
            .skip(1)
            .map(|a| a.to_string_lossy().into_owned())
            .collect();
        let mut args = parse_args(&argv);
        if args.cwd.is_none()
            && let Some(dir) = cmdline.cwd()
        {
            args.cwd = Some(dir.to_string_lossy().into_owned());
        }
        WindowState::open(app, cfg, th, args);
        glib::ExitCode::SUCCESS
    });

    app.run()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_parse_args() {
        let argv: Vec<String> = [
            "--directory",
            "/tmp",
            "--mini",
            "--hold",
            "--title",
            "Test",
            "--",
            "htop",
            "-d",
            "5",
        ]
        .iter()
        .map(|s| (*s).to_string())
        .collect();
        let a = parse_args(&argv);
        assert_eq!(a.cwd.as_deref(), Some("/tmp"));
        assert!(a.mini);
        assert!(a.hold);
        assert_eq!(a.title.as_deref(), Some("Test"));
        assert_eq!(
            a.command,
            Some(vec!["htop".into(), "-d".into(), "5".into()])
        );
    }
}
