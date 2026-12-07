//! Panneau Options complet à onglets (Apparence / Curseur / Shell / Aide) avec mise à jour en direct.

use gtk4::prelude::*;
use std::cell::Cell;
use std::process::Command;
use std::rc::Rc;

use crate::config::{
    fish_config_path, ConfigStore, NIVEAUX_FOND, POSITIONS_ONGLETS, SHELLS_DISPONIBLES,
    STYLES_ONGLETS,
};

fn polices_mono_disponibles(actuelle: &str) -> Vec<String> {
    let base = [
        "FiraCode Nerd Font Mono",
        "Cascadia Code NF",
        "JetBrains Mono",
        "Adwaita Mono",
        "Monospace",
    ];
    let mut liste: Vec<String> = Vec::new();
    if let Ok(out) = Command::new("fc-list")
        .args([":spacing=100", "family"])
        .output()
        && out.status.success()
    {
        let txt = String::from_utf8_lossy(&out.stdout);
        let mut trouvees: Vec<String> = txt
            .lines()
            .filter_map(|l| l.split(',').next().map(|s| s.trim().to_string()))
            .filter(|s| !s.is_empty())
            .collect();
        trouvees.sort();
        trouvees.dedup();
        for b in base {
            if trouvees.iter().any(|t| t == b) {
                liste.push(b.to_string());
            }
        }
        for t in trouvees {
            if !liste.contains(&t) && liste.len() < 12 {
                liste.push(t);
            }
        }
    }
    if liste.is_empty() {
        liste = base.iter().map(|s| (*s).to_string()).collect();
    }
    if !liste.iter().any(|p| p == actuelle) {
        liste.insert(0, actuelle.to_string());
    }
    liste
}

pub fn build_options_panel(
    config: ConfigStore,
    on_close: Rc<dyn Fn()>,
    on_reset: Rc<dyn Fn()>,
) -> gtk4::Box {
    let outer = gtk4::Box::new(gtk4::Orientation::Vertical, 10);
    outer.set_size_request(360, 470);
    outer.set_margin_top(10);
    outer.set_margin_bottom(10);
    outer.set_margin_start(10);
    outer.set_margin_end(10);
    outer.add_css_class("basti-options");

    let syncing = Rc::new(Cell::new(false));
    let cfg = config.snapshot();

    // En-tête
    let head = gtk4::Box::new(gtk4::Orientation::Horizontal, 8);
    let titles = gtk4::Box::new(gtk4::Orientation::Vertical, 1);
    titles.set_hexpand(true);
    let t1 = gtk4::Label::new(Some("Options"));
    t1.set_xalign(0.0);
    t1.add_css_class("basti-options-title");
    let t2 = gtk4::Label::new(Some("Thème live basti-shell · Rust natif"));
    t2.set_xalign(0.0);
    t2.add_css_class("basti-options-subtitle");
    titles.append(&t1);
    titles.append(&t2);
    head.append(&titles);

    let btn_close = gtk4::Button::from_icon_name("window-close-symbolic");
    btn_close.add_css_class("basti-icon-btn");
    btn_close.set_tooltip_text(Some("Fermer (Échap)"));
    let oc = on_close.clone();
    btn_close.connect_clicked(move |_| oc());
    head.append(&btn_close);
    outer.append(&head);

    // Barre segmentée à 4 onglets
    let stack = gtk4::Stack::new();
    stack.set_transition_type(gtk4::StackTransitionType::SlideLeftRight);
    stack.set_transition_duration(150);
    stack.set_vexpand(true);

    let seg_bar = gtk4::Box::new(gtk4::Orientation::Horizontal, 3);
    seg_bar.set_homogeneous(true);
    seg_bar.add_css_class("basti-seg-bar");

    let tabs_meta = [
        ("apparence", "Apparence"),
        ("curseur", "Curseur"),
        ("shell", "Shell"),
        ("aide", "Aide"),
    ];
    let seg_buttons: Rc<Vec<(&'static str, gtk4::Button)>> = Rc::new(
        tabs_meta
            .iter()
            .enumerate()
            .map(|(idx, &(id, lbl))| {
                let b = gtk4::Button::with_label(lbl);
                b.add_css_class("basti-seg-btn");
                if idx == 0 {
                    b.add_css_class("active");
                }
                seg_bar.append(&b);
                (id, b)
            })
            .collect(),
    );
    for (id, b) in seg_buttons.iter() {
        let target = *id;
        let st = stack.clone();
        let all = seg_buttons.clone();
        b.connect_clicked(move |_| {
            st.set_visible_child_name(target);
            for (oid, ob) in all.iter() {
                if *oid == target {
                    ob.add_css_class("active");
                } else {
                    ob.remove_css_class("active");
                }
            }
        });
    }
    outer.append(&seg_bar);

    // === PAGE 1 : APPARENCE ===
    let (sc_app, p_app) = page_container();
    let c_win = card(&p_app, "Fenêtre");
    add_slider(
        &c_win,
        &sc_app,
        "Opacité du fond",
        0.45,
        1.0,
        0.02,
        cfg.opacite,
        syncing.clone(),
        |v| format!("{} %", (v * 100.0).round() as i32),
        {
            let c = config.clone();
            move |v| c.update(|x| x.opacite = v)
        },
    );
    add_slider(
        &c_win,
        &sc_app,
        "Marge interne (padding)",
        0.0,
        28.0,
        2.0,
        cfg.padding as f64,
        syncing.clone(),
        |v| format!("{} px", v.round() as i32),
        {
            let c = config.clone();
            move |v| c.update(|x| x.padding = v.round() as i32)
        },
    );
    add_sub_label(&c_win, "Teinte du fond");
    add_pills(&c_win, NIVEAUX_FOND, &cfg.niveau_fond, {
        let c = config.clone();
        move |val| c.update(|x| x.niveau_fond = val.to_string())
    });

    let c_font = card(&p_app, "Police & lisibilité");
    let polices = polices_mono_disponibles(&cfg.police);
    let polices_refs: Vec<&str> = polices.iter().map(String::as_str).collect();
    let dd = gtk4::DropDown::from_strings(&polices_refs);
    bloquer_scroll_widget(&dd, &sc_app);
    if let Some(pos) = polices.iter().position(|p| p == &cfg.police) {
        dd.set_selected(pos as u32);
    }
    let polices_rc = Rc::new(polices);
    let cfg_p = config.clone();
    let syn_p = syncing.clone();
    dd.connect_selected_notify(move |d| {
        if syn_p.get() {
            return;
        }
        if let Some(nom) = polices_rc.get(d.selected() as usize) {
            let nom = nom.clone();
            cfg_p.update(|x| x.police = nom);
        }
    });
    c_font.append(&dd);

    let row_sz = gtk4::Box::new(gtk4::Orientation::Horizontal, 6);
    let lbl_sz = gtk4::Label::new(Some("Taille"));
    lbl_sz.set_xalign(0.0);
    lbl_sz.set_hexpand(true);
    lbl_sz.add_css_class("basti-row-label");
    let val_sz = gtk4::Label::new(Some(&format!("{:.1} pt", cfg.taille_police)));
    val_sz.add_css_class("basti-row-value");
    let btn_m = gtk4::Button::with_label("−");
    btn_m.add_css_class("basti-pill");
    let btn_p = gtk4::Button::with_label("+");
    btn_p.add_css_class("basti-pill");
    {
        let c = config.clone();
        let l = val_sz.clone();
        btn_m.connect_clicked(move |_| {
            c.update(|x| x.taille_police -= 0.5);
            l.set_label(&format!("{:.1} pt", c.snapshot().taille_police));
        });
    }
    {
        let c = config.clone();
        let l = val_sz.clone();
        btn_p.connect_clicked(move |_| {
            c.update(|x| x.taille_police += 0.5);
            l.set_label(&format!("{:.1} pt", c.snapshot().taille_police));
        });
    }
    row_sz.append(&lbl_sz);
    row_sz.append(&btn_m);
    row_sz.append(&val_sz);
    row_sz.append(&btn_p);
    c_font.append(&row_sz);

    add_slider(
        &c_font,
        &sc_app,
        "Interligne",
        1.0,
        1.35,
        0.05,
        cfg.interligne,
        syncing.clone(),
        |v| format!("{v:.2}×"),
        {
            let c = config.clone();
            move |v| c.update(|x| x.interligne = v)
        },
    );
    add_switch(
        &c_font,
        "Texte gras plus lumineux",
        cfg.bold_is_bright,
        syncing.clone(),
        {
            let c = config.clone();
            move |v| c.update(|x| x.bold_is_bright = v)
        },
    );

    let c_bar = card(&p_app, "Barre d'onglets");
    add_sub_label(&c_bar, "Position");
    add_pills(&c_bar, POSITIONS_ONGLETS, &cfg.position_onglets, {
        let c = config.clone();
        move |val| c.update(|x| x.position_onglets = val.to_string())
    });
    add_sub_label(&c_bar, "Style");
    add_pills(&c_bar, STYLES_ONGLETS, &cfg.style_onglets, {
        let c = config.clone();
        move |val| c.update(|x| x.style_onglets = val.to_string())
    });
    stack.add_named(&sc_app, Some("apparence"));

    // === PAGE 2 : CURSEUR & ANIM ===
    let (sc_cur, p_cur) = page_container();
    let c_cur = card(&p_cur, "Curseur");
    add_pills(
        &c_cur,
        &[("ibeam", "Barre |"), ("block", "Bloc █"), ("underline", "Ligne _")],
        &cfg.curseur_forme,
        {
            let c = config.clone();
            move |val| c.update(|x| x.curseur_forme = val.to_string())
        },
    );
    add_switch(&c_cur, "Clignotement", cfg.curseur_clignote, syncing.clone(), {
        let c = config.clone();
        move |v| c.update(|x| x.curseur_clignote = v)
    });

    let c_tr = card(&p_cur, "Animation TP (façon Kitty)");
    add_switch(&c_tr, "Traînée fluide", cfg.curseur_trail, syncing.clone(), {
        let c = config.clone();
        move |v| c.update(|x| x.curseur_trail = v)
    });
    add_slider(
        &c_tr,
        &sc_cur,
        "Durée de la traînée",
        0.06,
        0.45,
        0.02,
        cfg.curseur_trail_duree,
        syncing.clone(),
        |v| format!("{} ms", (v * 1000.0).round() as i32),
        {
            let c = config.clone();
            move |v| c.update(|x| x.curseur_trail_duree = v)
        },
    );
    add_slider(
        &c_tr,
        &sc_cur,
        "Seuil de déclenchement",
        1.0,
        6.0,
        1.0,
        cfg.curseur_trail_seuil as f64,
        syncing.clone(),
        |v| format!("{} cases", v.round() as i32),
        {
            let c = config.clone();
            move |v| c.update(|x| x.curseur_trail_seuil = v.round() as i32)
        },
    );

    let c_clip = card(&p_cur, "Presse-papiers");
    add_switch(
        &c_clip,
        "Ctrl+C / Ctrl+V intelligent",
        cfg.ctrl_cv_intelligent,
        syncing.clone(),
        {
            let c = config.clone();
            move |v| c.update(|x| x.ctrl_cv_intelligent = v)
        },
    );
    add_switch(
        &c_clip,
        "Copier auto à la sélection",
        cfg.copy_on_select,
        syncing.clone(),
        {
            let c = config.clone();
            move |v| c.update(|x| x.copy_on_select = v)
        },
    );
    stack.add_named(&sc_cur, Some("curseur"));

    // === PAGE 3 : SHELL & ONGLETS ===
    let (sc_sh, p_sh) = page_container();
    let c_sh = card(&p_sh, "Shell par défaut");
    add_pills(&c_sh, SHELLS_DISPONIBLES, &cfg.shell, {
        let c = config.clone();
        move |val| c.update(|x| x.shell = val.to_string())
    });
    let hint = gtk4::Label::new(Some(
        "S'applique aux nouveaux onglets et splits. fish active les suggestions grisées (Flèche droite) + fzf (Ctrl+R).",
    ));
    hint.set_xalign(0.0);
    hint.set_wrap(true);
    hint.add_css_class("basti-hint");
    c_sh.append(&hint);

    let c_tab = card(&p_sh, "Onglets & splits");
    add_switch(&c_tab, "Numéros (1, 2…)", cfg.onglets_index, syncing.clone(), {
        let c = config.clone();
        move |v| c.update(|x| x.onglets_index = v)
    });
    add_switch(&c_tab, "Icônes par appli", cfg.onglets_icone, syncing.clone(), {
        let c = config.clone();
        move |v| c.update(|x| x.onglets_icone = v)
    });
    add_switch(&c_tab, "Commande active", cfg.onglets_commande, syncing.clone(), {
        let c = config.clone();
        move |v| c.update(|x| x.onglets_commande = v)
    });
    add_switch(
        &c_tab,
        "Atténuer splits inactifs",
        cfg.splits_attenuer_inactifs,
        syncing.clone(),
        {
            let c = config.clone();
            move |v| c.update(|x| x.splits_attenuer_inactifs = v)
        },
    );
    add_slider(
        &c_tab,
        &sc_sh,
        "Longueur max d'onglet",
        12.0,
        40.0,
        2.0,
        cfg.onglets_longueur_max as f64,
        syncing.clone(),
        |v| format!("{}", v.round() as usize),
        {
            let c = config.clone();
            move |v| c.update(|x| x.onglets_longueur_max = v.round() as usize)
        },
    );

    let c_beh = card(&p_sh, "Défilement & fermeture");
    add_sub_label(&c_beh, "Historique (lignes)");
    let sb_act = cfg.scrollback.to_string();
    add_pills(
        &c_beh,
        &[("5000", "5 000"), ("10000", "10 000"), ("50000", "50 000"), ("-1", "Illimité")],
        &sb_act,
        {
            let c = config.clone();
            move |val| {
                if let Ok(n) = val.parse::<i64>() {
                    c.update(|x| x.scrollback = n);
                }
            }
        },
    );
    add_switch(
        &c_beh,
        "Revenir en bas à la saisie",
        cfg.scroll_on_keystroke,
        syncing.clone(),
        {
            let c = config.clone();
            move |v| c.update(|x| x.scroll_on_keystroke = v)
        },
    );
    add_switch(
        &c_beh,
        "Revenir en bas à la sortie",
        cfg.scroll_on_output,
        syncing.clone(),
        {
            let c = config.clone();
            move |v| c.update(|x| x.scroll_on_output = v)
        },
    );
    add_switch(
        &c_beh,
        "Confirmer la fermeture",
        cfg.confirmation_fermeture,
        syncing,
        {
            let c = config.clone();
            move |v| c.update(|x| x.confirmation_fermeture = v)
        },
    );
    stack.add_named(&sc_sh, Some("shell"));

    // === PAGE 4 : AIDE & FICHIERS ===
    let (sc_aide, p_aide) = page_container();
    let c_keys = card(&p_aide, "Raccourcis");
    for (desc, keys) in [
        ("Nouvel onglet (même dossier)", "Ctrl+Shift+T"),
        ("Fermer vue / onglet", "Ctrl+Shift+W"),
        ("Renommer l'onglet", "Ctrl+Shift+R"),
        ("Diviser gauche / droite", "Ctrl+Shift+E"),
        ("Diviser haut / bas", "Ctrl+Shift+O"),
        ("Changer de split", "Alt+Flèches"),
        ("Changer d'onglet", "Shift+←/→"),
        ("Aller à l'onglet 1..9", "Alt+1..9"),
        ("Rechercher dans le terminal", "Ctrl+Shift+F"),
        ("Historique flou (fish + fzf)", "Ctrl+R"),
        ("Accepter suggestion (fish)", "Flèche →"),
        ("Zoomer / réinitialiser", "Ctrl+Molette / à"),
        ("Options / Plein écran", "Ctrl+, / F11"),
    ] {
        let r = gtk4::Box::new(gtk4::Orientation::Horizontal, 8);
        let l = gtk4::Label::new(Some(desc));
        l.set_xalign(0.0);
        l.set_hexpand(true);
        l.add_css_class("basti-row-label");
        let k = gtk4::Label::new(Some(keys));
        k.add_css_class("basti-kbd");
        r.append(&l);
        r.append(&k);
        c_keys.append(&r);
    }

    let c_files = card(&p_aide, "Fichiers & remise à zéro");
    let row_f = gtk4::Box::new(gtk4::Orientation::Horizontal, 6);
    let btn_json = gtk4::Button::with_label("reglages.json");
    btn_json.set_hexpand(true);
    btn_json.add_css_class("basti-pill");
    {
        let c = config.clone();
        btn_json.connect_clicked(move |_| {
            c.save_now();
            let _ = Command::new("xdg-open").arg("--").arg(c.path()).spawn();
        });
    }
    let btn_fish = gtk4::Button::with_label("config.fish");
    btn_fish.set_hexpand(true);
    btn_fish.add_css_class("basti-pill");
    btn_fish.connect_clicked(|_| {
        let p = fish_config_path();
        if p.exists() {
            let _ = Command::new("xdg-open").arg("--").arg(p).spawn();
        }
    });
    row_f.append(&btn_json);
    row_f.append(&btn_fish);
    c_files.append(&row_f);

    let btn_rst = gtk4::Button::with_label("Réinitialiser tous les réglages");
    btn_rst.add_css_class("basti-pill");
    btn_rst.connect_clicked(move |_| {
        config.reset();
        on_reset();
    });
    c_files.append(&btn_rst);
    stack.add_named(&sc_aide, Some("aide"));

    outer.append(&stack);
    outer
}

fn page_container() -> (gtk4::ScrolledWindow, gtk4::Box) {
    let sc = gtk4::ScrolledWindow::new();
    sc.set_policy(gtk4::PolicyType::Never, gtk4::PolicyType::Automatic);
    sc.set_vexpand(true);
    let bx = gtk4::Box::new(gtk4::Orientation::Vertical, 10);
    bx.set_margin_top(2);
    bx.set_margin_bottom(6);
    bx.set_margin_end(4);
    sc.set_child(Some(&bx));
    (sc, bx)
}

fn card(parent: &gtk4::Box, title: &str) -> gtk4::Box {
    let bx = gtk4::Box::new(gtk4::Orientation::Vertical, 8);
    bx.add_css_class("basti-card");
    let lbl = gtk4::Label::new(Some(&title.to_uppercase()));
    lbl.set_xalign(0.0);
    lbl.add_css_class("basti-section-label");
    bx.append(&lbl);
    parent.append(&bx);
    bx
}

fn add_sub_label(parent: &gtk4::Box, text: &str) {
    let lbl = gtk4::Label::new(Some(text));
    lbl.set_xalign(0.0);
    lbl.add_css_class("basti-row-label");
    parent.append(&lbl);
}

fn add_switch(
    parent: &gtk4::Box,
    text: &str,
    initial: bool,
    syncing: Rc<Cell<bool>>,
    on_change: impl Fn(bool) + 'static,
) {
    let row = gtk4::Box::new(gtk4::Orientation::Horizontal, 8);
    let lbl = gtk4::Label::new(Some(text));
    lbl.set_xalign(0.0);
    lbl.set_hexpand(true);
    lbl.add_css_class("basti-row-label");
    let sw = gtk4::Switch::new();
    sw.set_active(initial);
    sw.set_valign(gtk4::Align::Center);
    sw.connect_active_notify(move |s| {
        if !syncing.get() {
            on_change(s.is_active());
        }
    });
    row.append(&lbl);
    row.append(&sw);
    parent.append(&row);
}

/// Empêche la molette / le pavé tactile de modifier un slider ou menu déroulant au survol,
/// tout en laissant le panneau Options défiler normalement.
fn bloquer_scroll_widget(widget: &impl IsA<gtk4::Widget>, scroll: &gtk4::ScrolledWindow) {
    let ctrl = gtk4::EventControllerScroll::new(
        gtk4::EventControllerScrollFlags::VERTICAL | gtk4::EventControllerScrollFlags::HORIZONTAL,
    );
    ctrl.set_propagation_phase(gtk4::PropagationPhase::Capture);
    let sc = scroll.clone();
    ctrl.connect_scroll(move |_, _dx, dy| {
        let vadj = sc.vadjustment();
        let max = (vadj.upper() - vadj.page_size()).max(vadj.lower());
        let next = (vadj.value() + dy * 36.0).clamp(vadj.lower(), max);
        vadj.set_value(next);
        gtk4::glib::Propagation::Stop
    });
    widget.add_controller(ctrl);
}

#[allow(clippy::too_many_arguments)]
fn add_slider(
    parent: &gtk4::Box,
    scroll: &gtk4::ScrolledWindow,
    text: &str,
    min: f64,
    max: f64,
    step: f64,
    initial: f64,
    syncing: Rc<Cell<bool>>,
    format_val: impl Fn(f64) -> String + 'static,
    on_change: impl Fn(f64) + 'static,
) {
    let head = gtk4::Box::new(gtk4::Orientation::Horizontal, 6);
    let lbl = gtk4::Label::new(Some(text));
    lbl.set_xalign(0.0);
    lbl.set_hexpand(true);
    lbl.add_css_class("basti-row-label");
    let v_lbl = gtk4::Label::new(Some(&format_val(initial)));
    v_lbl.add_css_class("basti-row-value");
    head.append(&lbl);
    head.append(&v_lbl);
    parent.append(&head);

    let sc = gtk4::Scale::with_range(gtk4::Orientation::Horizontal, min, max, step);
    sc.set_draw_value(false);
    sc.set_value(initial);
    bloquer_scroll_widget(&sc, scroll);
    sc.connect_value_changed(move |s| {
        if syncing.get() {
            return;
        }
        let v = s.value();
        v_lbl.set_label(&format_val(v));
        on_change(v);
    });
    parent.append(&sc);
}

fn add_pills(
    parent: &gtk4::Box,
    items: &[(&'static str, &'static str)],
    current: &str,
    on_select: impl Fn(&'static str) + 'static,
) {
    let flow = gtk4::FlowBox::new();
    flow.set_selection_mode(gtk4::SelectionMode::None);
    flow.set_row_spacing(6);
    flow.set_column_spacing(6);
    flow.set_max_children_per_line(4);

    let buttons: Rc<Vec<(&'static str, gtk4::Button)>> = Rc::new(
        items
            .iter()
            .map(|&(k, label)| {
                let b = gtk4::Button::with_label(label);
                b.add_css_class("basti-pill");
                if k == current {
                    b.add_css_class("selected");
                }
                flow.append(&b);
                (k, b)
            })
            .collect(),
    );

    let cb = Rc::new(on_select);
    for (k, b) in buttons.iter() {
        let key = *k;
        let all = buttons.clone();
        let cb = cb.clone();
        b.connect_clicked(move |_| {
            cb(key);
            for (ok, ob) in all.iter() {
                if *ok == key {
                    ob.add_css_class("selected");
                } else {
                    ob.remove_css_class("selected");
                }
            }
        });
    }
    parent.append(&flow);
}
