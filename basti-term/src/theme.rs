//! Palette dynamique synchronisée avec basti-shell et CSS léger raccord avec le bureau.

use gtk4::gdk;
use gtk4::gio::{self, prelude::*};
use gtk4::glib;
use gtk4::CssProvider;
use serde_json::Value;
use std::cell::RefCell;
use std::fs;
use std::path::{Path, PathBuf};
use std::rc::Rc;

use crate::config::{home_dir, Config, ConfigStore};

#[derive(Debug, Clone)]
pub struct Palette {
    pub primary: String,
    pub on_primary: String,
    pub primary_container: String,
    pub error: String,
    pub surface_container_lowest: String,
    pub surface_container_low: String,
    pub surface_container: String,
    pub surface_container_high: String,
    pub surface_container_highest: String,
    pub on_surface: String,
    pub on_surface_variant: String,
    pub outline: String,
    pub outline_variant: String,
}

impl Default for Palette {
    fn default() -> Self {
        Self {
            primary: "#87d6bd".into(),
            on_primary: "#00382c".into(),
            primary_container: "#005140".into(),
            error: "#ffb4ab".into(),
            surface_container_lowest: "#090f0d".into(),
            surface_container_low: "#171d1a".into(),
            surface_container: "#1b211e".into(),
            surface_container_high: "#252b29".into(),
            surface_container_highest: "#303633".into(),
            on_surface: "#dee4e0".into(),
            on_surface_variant: "#bfc9c3".into(),
            outline: "#89938e".into(),
            outline_variant: "#3f4945".into(),
        }
    }
}

impl Palette {
    pub fn fond_pour(&self, niveau: &str) -> &str {
        match niveau {
            "surface_container_lowest" => &self.surface_container_lowest,
            "surface_container_low" => &self.surface_container_low,
            "surface_container_high" => &self.surface_container_high,
            _ => &self.surface_container,
        }
    }

    pub fn load_from(path: &Path) -> Self {
        let mut p = Self::default();
        let Ok(raw) = fs::read_to_string(path) else {
            return p;
        };
        let Ok(Value::Object(map)) = serde_json::from_str::<Value>(&raw) else {
            return p;
        };
        let get = |k: &str, dst: &mut String| {
            if let Some(s) = map.get(k).and_then(Value::as_str)
                && est_hex_valide(s)
            {
                *dst = s.to_string();
            }
        };
        get("primary", &mut p.primary);
        get("on_primary", &mut p.on_primary);
        get("primary_container", &mut p.primary_container);
        get("error", &mut p.error);
        get("surface_container_lowest", &mut p.surface_container_lowest);
        get("surface_container_low", &mut p.surface_container_low);
        get("surface_container", &mut p.surface_container);
        get("surface_container_high", &mut p.surface_container_high);
        get("surface_container_highest", &mut p.surface_container_highest);
        get("on_surface", &mut p.on_surface);
        get("on_surface_variant", &mut p.on_surface_variant);
        get("outline", &mut p.outline);
        get("outline_variant", &mut p.outline_variant);
        p
    }
}

pub fn palette_path() -> PathBuf {
    let base = std::env::var_os("XDG_STATE_HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| home_dir().join(".local/state"));
    base.join("basti-shell").join("couleurs.json")
}

pub fn est_hex_valide(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 7 && b[0] == b'#' && b[1..].iter().all(u8::is_ascii_hexdigit)
}

pub fn hex_to_rgb(hexa: &str) -> (f64, f64, f64) {
    let r = u8::from_str_radix(&hexa[1..3], 16).unwrap_or(0) as f64 / 255.0;
    let g = u8::from_str_radix(&hexa[3..5], 16).unwrap_or(0) as f64 / 255.0;
    let b = u8::from_str_radix(&hexa[5..7], 16).unwrap_or(0) as f64 / 255.0;
    (r, g, b)
}

fn rgb_to_hex(r: f64, g: f64, b: f64) -> String {
    format!(
        "#{:02x}{:02x}{:02x}",
        (r.clamp(0.0, 1.0) * 255.0).round() as u8,
        (g.clamp(0.0, 1.0) * 255.0).round() as u8,
        (b.clamp(0.0, 1.0) * 255.0).round() as u8
    )
}

fn rgb_to_hue(r: f64, g: f64, b: f64) -> f64 {
    let max = r.max(g).max(b);
    let min = r.min(g).min(b);
    let d = max - min;
    if d < 1e-6 {
        return 0.0;
    }
    let h = if (max - r).abs() < 1e-6 {
        ((g - b) / d) % 6.0
    } else if (max - g).abs() < 1e-6 {
        (b - r) / d + 2.0
    } else {
        (r - g) / d + 4.0
    };
    (h * 60.0).rem_euclid(360.0)
}

fn hsl_to_rgb(h_deg: f64, l: f64, s: f64) -> (f64, f64, f64) {
    let c = (1.0 - (2.0 * l - 1.0).abs()) * s;
    let x = c * (1.0 - (((h_deg / 60.0) % 2.0) - 1.0).abs());
    let m = l - c / 2.0;
    let (r, g, b) = match h_deg as i32 {
        0..=59 => (c, x, 0.0),
        60..=119 => (x, c, 0.0),
        120..=179 => (0.0, c, x),
        180..=239 => (0.0, x, c),
        240..=299 => (x, 0.0, c),
        _ => (c, 0.0, x),
    };
    (r + m, g + m, b + m)
}

fn ansi_shift(teinte: f64, principale: &str, lum: f64, sat: f64) -> String {
    let (pr, pg, pb) = hex_to_rgb(principale);
    let h_p = rgb_to_hue(pr, pg, pb);
    let ecart = (h_p - teinte + 180.0).rem_euclid(360.0) - 180.0;
    let h = (teinte + ecart * 0.06).rem_euclid(360.0);
    let (r, g, b) = hsl_to_rgb(h, lum, sat);
    rgb_to_hex(r, g, b)
}

pub fn palette_ansi_hex(p: &Palette) -> Vec<String> {
    let teintes = [0.0, 130.0, 45.0, 215.0, 300.0, 180.0];
    let mut out = Vec::with_capacity(16);
    out.push(p.surface_container_high.clone());
    for t in teintes {
        out.push(ansi_shift(t, &p.primary, 0.68, 0.55));
    }
    out.push(p.on_surface_variant.clone());
    out.push(p.outline.clone());
    for t in teintes {
        out.push(ansi_shift(t, &p.primary, 0.80, 0.65));
    }
    out.push(p.on_surface.clone());
    out
}

fn rgba_css(hexa: &str, alpha: f64) -> String {
    let (r, g, b) = hex_to_rgb(hexa);
    format!(
        "rgba({}, {}, {}, {:.3})",
        (r * 255.0).round() as u8,
        (g * 255.0).round() as u8,
        (b * 255.0).round() as u8,
        alpha.clamp(0.0, 1.0)
    )
}

pub fn gdk_rgba(hexa: &str, alpha: f64) -> gdk::RGBA {
    let (r, g, b) = hex_to_rgb(hexa);
    gdk::RGBA::new(r as f32, g as f32, b as f32, alpha.clamp(0.0, 1.0) as f32)
}

pub fn construire_css(p: &Palette, cfg: &Config) -> String {
    let op = cfg.opacite;
    let fond_hex = p.fond_pour(&cfg.niveau_fond);
    let fond_fenetre = rgba_css(fond_hex, op);
    let fond_barre = rgba_css(&p.surface_container_low, (op + 0.05).min(1.0));
    let fond_tiroir = rgba_css(&p.surface_container_low, (op + 0.08).min(1.0));
    let fond_carte = rgba_css(&p.surface_container_high, 0.62);
    let fond_onglet = rgba_css(&p.surface_container_high, 0.68);
    let fond_hover = rgba_css(&p.surface_container_highest, 0.90);
    let bord = rgba_css(&p.outline_variant, 0.45);
    let accent = &p.primary;
    let accent_doux = rgba_css(accent, 0.20);
    let accent_bord = rgba_css(accent, 0.55);
    let texte = &p.on_surface;
    let texte_sec = &p.on_surface_variant;
    let on_primary = &p.on_primary;
    let erreur = &p.error;
    let inactif_op = if cfg.splits_attenuer_inactifs { "0.80" } else { "1.0" };

    let tab_style_css = match cfg.style_onglets.as_str() {
        "souligne" => format!(
            r#"
            tabbar tab {{
                background: transparent;
                color: {texte_sec};
                border-radius: 8px 8px 0 0;
                border-bottom: 2px solid transparent;
                margin: 3px 2px 0 2px;
                transition: background-color 150ms cubic-bezier(0.22, 1, 0.36, 1),
                            color 150ms ease, border-color 150ms ease;
            }}
            tabbar tab:hover {{
                background-color: {fond_onglet};
                color: {texte};
            }}
            tabbar tab:selected {{
                background-color: {accent_doux};
                color: {texte};
                border-bottom-color: {accent};
                font-weight: 600;
            }}
            "#
        ),
        "minimal" => format!(
            r#"
            tabbar tab {{
                background: transparent;
                color: {texte_sec};
                border-radius: 8px;
                border: 1px solid transparent;
                margin: 3px 2px;
                transition: background-color 150ms ease, color 150ms ease, border-color 150ms ease;
            }}
            tabbar tab:hover {{
                background-color: {fond_onglet};
                color: {texte};
            }}
            tabbar tab:selected {{
                background-color: {fond_hover};
                color: {accent};
                border-color: {accent_bord};
                font-weight: 600;
            }}
            "#
        ),
        _ => format!(
            r#"
            tabbar tab {{
                background-color: {fond_onglet};
                color: {texte_sec};
                border-radius: 10px;
                border: 1px solid transparent;
                margin: 4px 2px;
                transition: background-color 150ms cubic-bezier(0.22, 1, 0.36, 1),
                            color 150ms ease, box-shadow 150ms ease;
            }}
            tabbar tab:hover {{
                background-color: {fond_hover};
                color: {texte};
                border-color: {bord};
            }}
            tabbar tab:selected {{
                background-color: {accent};
                color: {on_primary};
                font-weight: 600;
                box-shadow: 0 2px 8px {};
            }}
            "#,
            rgba_css(accent, 0.22)
        ),
    };

    format!(
        r#"
        window.basti-term {{
            background-color: {fond_fenetre};
            color: {texte};
            font-family: "Inter", sans-serif;
        }}

        tabbar {{
            background-color: {fond_barre};
            border-bottom: 1px solid {bord};
            padding: 0 4px;
            min-height: 38px;
        }}

        tabbar tab {{
            min-height: 28px;
            padding: 0 8px;
        }}

        tabbar tab image {{
            -gtk-icon-size: 16px;
            margin: 0;
            padding: 0;
        }}

        tabbar tab label {{
            margin: 0;
            padding: 0;
        }}

        tabbar .start-action, tabbar .end-action {{
            padding: 3px 4px;
        }}

        {tab_style_css}

        .basti-icon-btn {{
            min-width: 30px;
            min-height: 30px;
            padding: 0 6px;
            border-radius: 9px;
            background: transparent;
            color: {texte_sec};
            transition: background-color 150ms cubic-bezier(0.22, 1, 0.36, 1), color 150ms ease;
        }}

        .basti-icon-btn:hover {{
            background-color: {fond_hover};
            color: {texte};
        }}

        .basti-icon-btn.toggled {{
            background-color: {accent};
            color: {on_primary};
        }}

        .basti-pane {{
            border: 1px solid transparent;
            transition: border-color 150ms ease, opacity 150ms ease;
        }}

        .basti-pane.split-active {{
            border-color: {accent_bord};
            opacity: 1.0;
        }}

        .basti-pane.split-inactive {{
            border-color: {bord};
            opacity: {inactif_op};
        }}

        .basti-pane-bar {{
            background-color: {fond_barre};
            border-bottom: 1px solid {bord};
            padding: 2px 6px;
            min-height: 24px;
        }}

        .basti-pane-dot {{
            font-size: 9px;
            color: {texte_sec};
        }}

        .basti-pane-dot.active {{
            color: {accent};
        }}

        .basti-pane-title {{
            font-size: 11px;
            color: {texte_sec};
        }}

        .basti-pane-btn {{
            min-width: 22px;
            min-height: 22px;
            padding: 0;
            border-radius: 6px;
            background: transparent;
            color: {texte_sec};
            transition: background-color 130ms ease, color 130ms ease;
        }}

        .basti-pane-btn:hover {{
            background-color: {fond_hover};
            color: {texte};
        }}

        .basti-pane-btn.close:hover {{
            background-color: {};
            color: {erreur};
        }}

        .basti-searchbar {{
            background-color: {fond_barre};
            border-bottom: 1px solid {bord};
            padding: 6px 10px;
        }}

        .basti-searchbar entry {{
            background-color: {fond_onglet};
            color: {texte};
            border: 1px solid {bord};
            border-radius: 9px;
            padding: 4px 10px;
        }}

        .basti-searchbar entry:focus-within {{
            border-color: {accent};
            box-shadow: 0 0 0 2px {accent_doux};
        }}

        .basti-error-bar {{
            background-color: {};
            border-bottom: 1px solid {erreur};
            color: {erreur};
            padding: 6px 12px;
            font-size: 12px;
        }}

        .basti-options {{
            background-color: transparent;
            color: {texte};
        }}

        .basti-options-title {{
            font-size: 15px;
            font-weight: 700;
            color: {texte};
        }}

        .basti-options-subtitle {{
            font-size: 11px;
            color: {texte_sec};
        }}

        .basti-seg-bar {{
            background-color: {};
            border: 1px solid {bord};
            border-radius: 10px;
            padding: 3px;
        }}

        .basti-seg-btn {{
            background: transparent;
            color: {texte_sec};
            border-radius: 7px;
            padding: 4px 8px;
            font-size: 11.5px;
            font-weight: 500;
            transition: background-color 140ms ease, color 140ms ease;
        }}

        .basti-seg-btn:hover {{
            color: {texte};
        }}

        .basti-seg-btn.active {{
            background-color: {accent};
            color: {on_primary};
            font-weight: 600;
        }}

        .basti-hint {{
            font-size: 11px;
            color: {texte_sec};
        }}

        .basti-kbd {{
            background-color: {};
            border: 1px solid {bord};
            border-radius: 6px;
            padding: 2px 7px;
            font-family: "FiraCode Nerd Font Mono", monospace;
            font-size: 11px;
            color: {accent};
        }}

        .basti-card {{
            background-color: {fond_carte};
            border: 1px solid {bord};
            border-radius: 12px;
            padding: 10px 12px;
        }}

        .basti-section-label {{
            font-size: 11px;
            font-weight: 700;
            letter-spacing: 0.08em;
            color: {accent};
            margin-bottom: 4px;
        }}

        .basti-row-label {{
            font-size: 12.5px;
            color: {texte};
        }}

        .basti-row-value {{
            font-size: 12px;
            font-weight: 600;
            color: {accent};
        }}

        .basti-pill {{
            background-color: {};
            color: {texte_sec};
            border-radius: 8px;
            padding: 4px 10px;
            font-size: 12px;
            border: 1px solid {bord};
            transition: background-color 150ms ease, color 150ms ease, border-color 150ms ease;
        }}

        .basti-pill:hover {{
            background-color: {fond_hover};
            color: {texte};
            border-color: {accent_bord};
        }}

        .basti-pill.selected {{
            background-color: {accent};
            color: {on_primary};
            border-color: {accent};
            font-weight: 600;
        }}

        scale trough {{
            min-height: 5px;
            border-radius: 999px;
            background-color: {};
        }}

        scale highlight {{
            border-radius: 999px;
            background-color: {accent};
        }}

        scale slider {{
            min-width: 14px;
            min-height: 14px;
            border-radius: 999px;
            background-color: {texte};
            border: 2px solid {accent};
        }}

        switch {{
            border-radius: 999px;
        }}

        switch:checked {{
            background-color: {accent};
        }}

        paned > separator {{
            background-color: {bord};
            min-width: 3px;
            min-height: 3px;
            transition: background-color 150ms ease;
        }}

        paned > separator:hover {{
            background-color: {accent};
        }}

        scrollbar slider {{
            min-width: 7px;
            min-height: 36px;
            border-radius: 999px;
            background-color: {};
            transition: background-color 150ms ease;
        }}

        scrollbar slider:hover, scrollbar slider:active {{
            background-color: {};
        }}

        popover.background > contents {{
            background-color: {fond_tiroir};
            border: 1px solid {bord};
            border-radius: 12px;
            padding: 6px;
        }}
        "#,
        rgba_css(erreur, 0.22),
        rgba_css(erreur, 0.18),
        rgba_css(&p.surface_container_lowest, 0.72),
        rgba_css(&p.surface_container_lowest, 0.85),
        rgba_css(&p.surface_container_low, 0.85),
        rgba_css(&p.surface_container_lowest, 0.90),
        rgba_css(texte_sec, 0.35),
        rgba_css(accent, 0.78),
    )
}

#[derive(Clone)]
pub struct ThemeManager {
    inner: Rc<RefCell<ThemeInner>>,
}

struct ThemeInner {
    config: ConfigStore,
    palette_path: PathBuf,
    palette: Palette,
    css: CssProvider,
    _monitor: Option<gio::FileMonitor>,
    debounce_source: Option<glib::SourceId>,
    next_id: u64,
    listeners: Vec<(u64, Box<dyn Fn()>)>,
}

impl ThemeManager {
    pub fn new(config: ConfigStore) -> Self {
        let p_path = palette_path();
        let palette = Palette::load_from(&p_path);
        let css = CssProvider::new();

        if let Some(display) = gdk::Display::default() {
            gtk4::style_context_add_provider_for_display(
                &display,
                &css,
                gtk4::STYLE_PROVIDER_PRIORITY_APPLICATION,
            );
        }

        let mgr = Self {
            inner: Rc::new(RefCell::new(ThemeInner {
                config: config.clone(),
                palette_path: p_path,
                palette,
                css,
                _monitor: None,
                debounce_source: None,
                next_id: 1,
                listeners: Vec::new(),
            })),
        };
        mgr.apply_css();
        mgr.watch_palette();

        let mgr_cfg = mgr.clone();
        config.subscribe(move |_| {
            mgr_cfg.apply_css();
            mgr_cfg.notify();
        });

        mgr
    }

    pub fn accent_hex(&self) -> String {
        self.inner.borrow().palette.primary.clone()
    }

    pub fn accent_rgb(&self) -> (f64, f64, f64) {
        hex_to_rgb(&self.inner.borrow().palette.primary)
    }

    pub fn terminal_colors(&self) -> (gdk::RGBA, gdk::RGBA, gdk::RGBA, gdk::RGBA, Vec<gdk::RGBA>) {
        let inner = self.inner.borrow();
        let cfg = inner.config.snapshot();
        let p = &inner.palette;
        let bg = gdk_rgba(p.fond_pour(&cfg.niveau_fond), cfg.opacite);
        let fg = gdk_rgba(&p.on_surface, 1.0);
        let cursor = gdk_rgba(&p.primary, 1.0);
        let sel = gdk_rgba(&p.primary_container, 1.0);
        let ansi = palette_ansi_hex(p)
            .into_iter()
            .map(|h| gdk_rgba(&h, 1.0))
            .collect();
        (bg, fg, cursor, sel, ansi)
    }

    pub fn apply_css(&self) {
        let inner = self.inner.borrow();
        let cfg = inner.config.snapshot();
        let css_str = construire_css(&inner.palette, &cfg);
        inner.css.load_from_string(&css_str);
    }

    pub fn subscribe(&self, cb: impl Fn() + 'static) -> u64 {
        let mut inner = self.inner.borrow_mut();
        let id = inner.next_id;
        inner.next_id += 1;
        inner.listeners.push((id, Box::new(cb)));
        id
    }

    pub fn unsubscribe(&self, id: u64) {
        self.inner.borrow_mut().listeners.retain(|(i, _)| *i != id);
    }

    fn notify(&self) {
        let count = self.inner.borrow().listeners.len();
        for idx in 0..count {
            let cb_ptr: *const dyn Fn() = {
                let inner = self.inner.borrow();
                match inner.listeners.get(idx) {
                    Some((_, cb)) => &**cb as *const dyn Fn(),
                    None => continue,
                }
            };
            unsafe { (*cb_ptr)() };
        }
    }

    fn watch_palette(&self) {
        let path = self.inner.borrow().palette_path.clone();
        let Some(parent) = path.parent() else {
            return;
        };
        if !parent.exists() {
            return;
        }
        let gfile = gio::File::for_path(parent);
        let Ok(mon) = gfile.monitor_directory(gio::FileMonitorFlags::NONE, gio::Cancellable::NONE)
        else {
            return;
        };
        let target_name = path.file_name().map(|n| n.to_os_string());
        let mgr = self.clone();
        mon.connect_changed(move |_, file, _, event| {
            let matches_name = file
                .basename()
                .and_then(|b| b.file_name().map(|n| n.to_os_string()))
                == target_name;
            if !matches_name {
                return;
            }
            if !matches!(
                event,
                gio::FileMonitorEvent::Changed
                    | gio::FileMonitorEvent::Created
                    | gio::FileMonitorEvent::ChangesDoneHint
                    | gio::FileMonitorEvent::MovedIn
            ) {
                return;
            }
            let mut inner = mgr.inner.borrow_mut();
            if let Some(src) = inner.debounce_source.take() {
                src.remove();
            }
            let mgr_reload = mgr.clone();
            inner.debounce_source = Some(glib::timeout_add_local_once(
                std::time::Duration::from_millis(150),
                move || {
                    {
                        let mut inn = mgr_reload.inner.borrow_mut();
                        inn.debounce_source = None;
                        inn.palette = Palette::load_from(&inn.palette_path);
                    }
                    mgr_reload.apply_css();
                    mgr_reload.notify();
                },
            ));
        });
        self.inner.borrow_mut()._monitor = Some(mon);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_anti_injection_css() {
        assert!(est_hex_valide("#1b211e"));
        assert!(!est_hex_valide("#1b211e; } * { color: red"));
        assert!(!est_hex_valide("#fff"));

        let dir = std::env::temp_dir().join(format!("basti-theme-test-{}", std::process::id()));
        let _ = fs::create_dir_all(&dir);
        let p = dir.join("couleurs.json");
        fs::write(
            &p,
            r##"{"primary": "#123456; } body { display: none", "surface_container": "#222826"}"##,
        )
        .unwrap();
        let pal = Palette::load_from(&p);
        assert_eq!(pal.primary, Palette::default().primary);
        assert_eq!(pal.surface_container, "#222826");
        let ansi = palette_ansi_hex(&pal);
        assert_eq!(ansi.len(), 16);
        assert!(ansi.iter().all(|h| est_hex_valide(h)));

        let css = construire_css(&pal, &Config::default());
        assert!(!css.contains("display: none"));
        let _ = fs::remove_dir_all(&dir);
    }
}
