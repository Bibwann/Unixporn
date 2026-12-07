//! Gestion des onglets, splits 50/50 récursifs sans zone morte et titres intelligents.

use gtk4::glib;
use gtk4::prelude::*;
use std::cell::RefCell;
use std::path::Path;
use std::rc::Rc;

use crate::config::{home_dir, Config, ConfigStore};
use crate::icons::detecter_app;
use crate::terminal::{pane_ptr_eq, PaneCallbacks, TerminalPane};
use crate::theme::ThemeManager;

fn est_shell(exe: &str) -> bool {
    matches!(exe, "bash" | "zsh" | "fish" | "sh" | "dash" | "nu" | "shell")
}

fn dossier_court(dossier: &str) -> String {
    let home = home_dir().to_string_lossy().into_owned();
    let wd = dossier.trim_end_matches('/');
    if wd.is_empty() {
        "/".into()
    } else if wd == home.trim_end_matches('/') {
        "~".into()
    } else {
        Path::new(wd)
            .file_name()
            .and_then(|n| n.to_str())
            .unwrap_or(wd)
            .to_string()
    }
}

pub fn formater_titre(
    cfg: &Config,
    index: usize,
    dossier: &str,
    exe: &str,
    nb_panneaux: usize,
    nom_manuel: &str,
) -> String {
    let exe_min = exe.trim().to_ascii_lowercase();
    let en_commande = !exe_min.is_empty() && !est_shell(&exe_min);
    let court = dossier_court(dossier);

    let mut libelle = if !nom_manuel.is_empty() {
        nom_manuel.to_string()
    } else if en_commande && cfg.onglets_commande {
        format!("{court} · {exe_min}")
    } else {
        court
    };

    let max = cfg.onglets_longueur_max;
    if max > 1 && libelle.chars().count() > max {
        let tronque: String = libelle.chars().take(max - 1).collect();
        libelle = format!("{}…", tronque.trim_end());
    }

    let mut texte = if cfg.onglets_index {
        format!("{index} · {libelle}")
    } else {
        libelle
    };
    if nb_panneaux > 1 {
        texte.push_str(&format!(" [{nb_panneaux}]"));
    }
    texte
}

#[derive(Clone)]
pub struct TabSession {
    pub container: gtk4::Box,
    inner: Rc<RefCell<SessionInner>>,
}

struct SessionInner {
    config: ConfigStore,
    theme: ThemeManager,
    panes: Vec<TerminalPane>,
    active_pane: TerminalPane,
    nom_manuel: String,
    on_update: Rc<dyn Fn()>,
    on_empty: Rc<dyn Fn(TabSession)>,
    on_action: Rc<dyn Fn(&str, TerminalPane)>,
}

impl TabSession {
    pub fn new(
        config: ConfigStore,
        theme: ThemeManager,
        cwd: Option<&str>,
        command: Option<&[String]>,
        hold: bool,
        on_update: Rc<dyn Fn()>,
        on_empty: Rc<dyn Fn(TabSession)>,
        on_action: Rc<dyn Fn(&str, TerminalPane)>,
    ) -> Self {
        let container = gtk4::Box::new(gtk4::Orientation::Vertical, 0);
        container.set_hexpand(true);
        container.set_vexpand(true);
        container.set_size_request(1, 1);

        let dummy_session_cell: Rc<RefCell<Option<TabSession>>> = Rc::new(RefCell::new(None));

        let pane = Self::build_pane(
            &dummy_session_cell,
            config.clone(),
            theme.clone(),
            cwd,
            command,
            hold,
            on_update.clone(),
            on_action.clone(),
        );
        container.append(&pane.widget);

        let session = Self {
            container,
            inner: Rc::new(RefCell::new(SessionInner {
                config,
                theme,
                panes: vec![pane.clone()],
                active_pane: pane,
                nom_manuel: String::new(),
                on_update,
                on_empty,
                on_action,
            })),
        };
        *dummy_session_cell.borrow_mut() = Some(session.clone());
        session.update_split_styles();
        session
    }

    #[allow(clippy::too_many_arguments)]
    fn build_pane(
        session_ref: &Rc<RefCell<Option<TabSession>>>,
        config: ConfigStore,
        theme: ThemeManager,
        cwd: Option<&str>,
        command: Option<&[String]>,
        hold: bool,
        on_update: Rc<dyn Fn()>,
        on_action: Rc<dyn Fn(&str, TerminalPane)>,
    ) -> TerminalPane {
        let sr_focus = session_ref.clone();
        let sr_exit = session_ref.clone();
        TerminalPane::new(
            config,
            theme,
            cwd,
            command,
            hold,
            PaneCallbacks {
                on_focus: Rc::new(move |p| {
                    if let Some(s) = sr_focus.borrow().as_ref() {
                        s.set_active_pane(p);
                    }
                }),
                on_exit: Rc::new(move |p| {
                    if let Some(s) = sr_exit.borrow().as_ref() {
                        s.close_pane(Some(p));
                    }
                }),
                on_title: on_update,
                on_action,
            },
        )
    }

    pub fn active_pane(&self) -> TerminalPane {
        self.inner.borrow().active_pane.clone()
    }

    pub fn pane_count(&self) -> usize {
        self.inner.borrow().panes.len()
    }

    pub fn manual_name(&self) -> String {
        self.inner.borrow().nom_manuel.clone()
    }

    pub fn set_manual_name(&self, name: String) {
        self.inner.borrow_mut().nom_manuel = name;
        (self.inner.borrow().on_update)();
    }

    fn set_active_pane(&self, pane: TerminalPane) {
        self.inner.borrow_mut().active_pane = pane;
        self.update_split_styles();
        (self.inner.borrow().on_update)();
    }

    fn update_split_styles(&self) {
        let inner = self.inner.borrow();
        let in_split = inner.panes.len() > 1;
        for p in &inner.panes {
            p.set_split_state(in_split, pane_ptr_eq(p, &inner.active_pane));
        }
    }

    pub fn split_pane(&self, target_opt: Option<TerminalPane>, orientation: gtk4::Orientation) {
        let (target, cwd, cfg, theme, on_update, on_action) = {
            let inner = self.inner.borrow();
            let t = target_opt.unwrap_or_else(|| inner.active_pane.clone());
            (
                t.clone(),
                t.current_cwd(),
                inner.config.clone(),
                inner.theme.clone(),
                inner.on_update.clone(),
                inner.on_action.clone(),
            )
        };

        let dim_avant = if orientation == gtk4::Orientation::Horizontal {
            target.widget.width()
        } else {
            target.widget.height()
        };

        let session_ref = Rc::new(RefCell::new(Some(self.clone())));
        let nouveau = Self::build_pane(
            &session_ref,
            cfg,
            theme,
            Some(&cwd),
            None,
            false,
            on_update.clone(),
            on_action,
        );

        let paned = gtk4::Paned::new(orientation);
        paned.set_hexpand(true);
        paned.set_vexpand(true);
        paned.set_size_request(1, 1);
        paned.set_wide_handle(true);
        paned.set_shrink_start_child(true);
        paned.set_shrink_end_child(true);
        paned.set_resize_start_child(true);
        paned.set_resize_end_child(true);

        if let Some(parent) = target.widget.parent() {
            if let Ok(parent_paned) = parent.clone().downcast::<gtk4::Paned>() {
                let is_start = parent_paned
                    .start_child()
                    .is_some_and(|c| c == target.widget);
                if is_start {
                    parent_paned.set_start_child(gtk4::Widget::NONE);
                    parent_paned.set_start_child(Some(&paned));
                } else {
                    parent_paned.set_end_child(gtk4::Widget::NONE);
                    parent_paned.set_end_child(Some(&paned));
                }
            } else if parent == self.container {
                self.container.remove(&target.widget);
                self.container.append(&paned);
            }
        }

        paned.set_start_child(Some(&target.widget));
        paned.set_end_child(Some(&nouveau.widget));

        // Positionne à 50/50 dès que la géométrie réelle du Paned est connue (jamais 0)
        let paned_weak = paned.downgrade();
        glib::idle_add_local_once(move || {
            if let Some(p) = paned_weak.upgrade() {
                let live_dim = if orientation == gtk4::Orientation::Horizontal {
                    p.width()
                } else {
                    p.height()
                };
                let dim = if live_dim > 40 { live_dim } else { dim_avant };
                if dim > 40 {
                    p.set_position(dim / 2);
                }
            }
        });

        {
            let mut inner = self.inner.borrow_mut();
            inner.panes.push(nouveau.clone());
            inner.active_pane = nouveau.clone();
        }
        self.update_split_styles();
        nouveau.focus();
        on_update();
    }

    pub fn focus_neighbor(&self, delta: isize) {
        let target = {
            let mut inner = self.inner.borrow_mut();
            if inner.panes.len() <= 1 {
                return;
            }
            let pos = inner
                .panes
                .iter()
                .position(|p| pane_ptr_eq(p, &inner.active_pane))
                .unwrap_or(0);
            let len = inner.panes.len() as isize;
            let next = ((pos as isize + delta).rem_euclid(len)) as usize;
            inner.active_pane = inner.panes[next].clone();
            inner.active_pane.clone()
        };
        self.update_split_styles();
        target.focus();
        (self.inner.borrow().on_update)();
    }

    pub fn close_pane(&self, pane: Option<TerminalPane>) {
        let (target, remaining, on_empty, on_update) = {
            let mut inner = self.inner.borrow_mut();
            let t = pane.unwrap_or_else(|| inner.active_pane.clone());
            let Some(idx) = inner.panes.iter().position(|p| pane_ptr_eq(p, &t)) else {
                return;
            };
            inner.panes.remove(idx);
            let rem = inner.panes.last().cloned();
            if let Some(ref r) = rem {
                inner.active_pane = r.clone();
            }
            (t, rem, inner.on_empty.clone(), inner.on_update.clone())
        };

        // Tue proprement le shell de CE panneau sans toucher aux autres panneaux de l'onglet
        target.terminate();

        if remaining.is_none() {
            on_empty(self.clone());
            return;
        }

        if let Some(parent) = target.widget.parent() {
            if let Ok(parent_paned) = parent.clone().downcast::<gtk4::Paned>() {
                let sibling = if parent_paned
                    .start_child()
                    .is_some_and(|c| c == target.widget)
                {
                    parent_paned.end_child()
                } else {
                    parent_paned.start_child()
                };
                parent_paned.set_start_child(gtk4::Widget::NONE);
                parent_paned.set_end_child(gtk4::Widget::NONE);

                if let Some(gp) = parent_paned.parent() {
                    if let Ok(gp_paned) = gp.clone().downcast::<gtk4::Paned>() {
                        if gp_paned
                            .start_child()
                            .is_some_and(|c| c == parent_paned)
                        {
                            gp_paned.set_start_child(sibling.as_ref());
                        } else {
                            gp_paned.set_end_child(sibling.as_ref());
                        }
                    } else if gp == self.container {
                        self.container.remove(&parent_paned);
                        if let Some(ref s) = sibling {
                            self.container.append(s);
                        }
                    }
                }
            } else if parent == self.container {
                self.container.remove(&target.widget);
            }
        }

        self.update_split_styles();
        if let Some(r) = remaining {
            r.focus();
        }
        on_update();
    }

    pub fn apply_config(&self) {
        let panes = self.inner.borrow().panes.clone();
        for p in panes {
            p.apply_config();
        }
        self.update_split_styles();
    }

    pub fn apply_theme(&self) {
        let panes = self.inner.borrow().panes.clone();
        for p in panes {
            p.apply_theme();
        }
    }

    pub fn title_and_app(&self, index: usize) -> (String, Option<String>) {
        let (cfg, panes, active_pane, manuel) = {
            let inner = self.inner.borrow();
            (
                inner.config.snapshot(),
                inner.panes.clone(),
                inner.active_pane.clone(),
                inner.nom_manuel.clone(),
            )
        };

        // Met à jour la mini-barre de chaque panneau quand l'onglet est divisé
        if panes.len() > 1 {
            for p in &panes {
                let d = dossier_court(&p.current_cwd());
                let (comm, cmdline) = p.active_process();
                let app = detecter_app(&comm, &cmdline);
                let lbl = if !est_shell(&app) {
                    format!("{d} · {app}")
                } else {
                    d
                };
                p.set_split_label(&lbl);
            }
        }

        let (comm, cmdline) = active_pane.active_process();
        let app = detecter_app(&comm, &cmdline);
        let titre = formater_titre(
            &cfg,
            index,
            &active_pane.current_cwd(),
            &app,
            panes.len(),
            &manuel,
        );
        let icon_key = if cfg.onglets_icone { Some(app) } else { None };
        (titre, icon_key)
    }

    pub fn terminate_all(&self) {
        let panes = self.inner.borrow().panes.clone();
        for p in panes {
            p.terminate();
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_formater_titre() {
        let cfg = Config::default();
        assert!(formater_titre(&cfg, 1, "/a/b/Court-of-Lies", "nvim", 2, "").contains("Court-of-Lies · nvim [2]"));
        assert!(formater_titre(&cfg, 1, &home_dir().to_string_lossy(), "bash", 1, "").contains("~"));
        assert!(formater_titre(&cfg, 2, "/tmp", "ssh", 1, "Serveur").contains("Serveur"));
    }
}
