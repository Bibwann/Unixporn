//! Gestion sécurisée et bornée de la configuration (~/.config/basti-term/reglages.json).

use serde::{Deserialize, Serialize};
use std::cell::RefCell;
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::os::unix::fs::{OpenOptionsExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::rc::Rc;

pub const NIVEAUX_FOND: &[(&str, &str)] = &[
    ("surface_container_lowest", "Très sombre"),
    ("surface_container_low", "Sombre"),
    ("surface_container", "Gris foncé"),
    ("surface_container_high", "Gris doux"),
];

pub const STYLES_ONGLETS: &[(&str, &str)] = &[
    ("pilules", "Pilules"),
    ("souligne", "Soulignés"),
    ("minimal", "Minimal"),
];

pub const POSITIONS_ONGLETS: &[(&str, &str)] = &[("haut", "Haut"), ("bas", "Bas")];

pub const SHELLS_DISPONIBLES: &[(&str, &str)] = &[
    ("fish", "fish (Rust)"),
    ("bash", "bash"),
    ("zsh", "zsh"),
];

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Config {
    pub shell: String,
    pub police: String,
    pub taille_police: f64,
    pub interligne: f64,
    pub bold_is_bright: bool,
    pub opacite: f64,
    pub padding: i32,
    pub niveau_fond: String,
    pub position_onglets: String,
    pub style_onglets: String,
    pub curseur_forme: String,
    pub curseur_clignote: bool,
    pub curseur_trail: bool,
    pub curseur_trail_duree: f64,
    pub curseur_trail_seuil: i32,
    pub scrollback: i64,
    pub scroll_on_keystroke: bool,
    pub scroll_on_output: bool,
    pub ctrl_cv_intelligent: bool,
    pub copy_on_select: bool,
    pub onglets_index: bool,
    pub onglets_icone: bool,
    pub onglets_commande: bool,
    pub onglets_longueur_max: usize,
    pub splits_attenuer_inactifs: bool,
    pub confirmation_fermeture: bool,
}

impl Default for Config {
    fn default() -> Self {
        Self {
            shell: "fish".into(),
            police: "FiraCode Nerd Font Mono".into(),
            taille_police: 11.5,
            interligne: 1.05,
            bold_is_bright: false,
            opacite: 0.90,
            padding: 10,
            niveau_fond: "surface_container".into(),
            position_onglets: "haut".into(),
            style_onglets: "pilules".into(),
            curseur_forme: "ibeam".into(),
            curseur_clignote: true,
            curseur_trail: true,
            curseur_trail_duree: 0.18,
            curseur_trail_seuil: 2,
            scrollback: 10_000,
            scroll_on_keystroke: true,
            scroll_on_output: false,
            ctrl_cv_intelligent: true,
            copy_on_select: false,
            onglets_index: true,
            onglets_icone: true,
            onglets_commande: true,
            onglets_longueur_max: 24,
            splits_attenuer_inactifs: true,
            confirmation_fermeture: false,
        }
    }
}

fn police_valide(s: &str) -> bool {
    let t = s.trim();
    !t.is_empty()
        && t.len() <= 80
        && t.bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b' ' | b'_' | b'.' | b',' | b'+' | b'-'))
}

impl Config {
    pub fn valider(&mut self) {
        let def = Self::default();
        if !SHELLS_DISPONIBLES.iter().any(|(k, _)| *k == self.shell) {
            self.shell = def.shell;
        }
        if !police_valide(&self.police) {
            self.police = def.police;
        } else {
            self.police = self.police.trim().to_string();
        }
        self.taille_police = if self.taille_police.is_finite() {
            (self.taille_police.clamp(6.0, 36.0) * 10.0).round() / 10.0
        } else {
            def.taille_police
        };
        self.interligne = if self.interligne.is_finite() {
            (self.interligne.clamp(1.0, 1.5) * 100.0).round() / 100.0
        } else {
            def.interligne
        };
        self.opacite = if self.opacite.is_finite() {
            (self.opacite.clamp(0.45, 1.0) * 100.0).round() / 100.0
        } else {
            def.opacite
        };
        self.padding = self.padding.clamp(0, 28);
        if !NIVEAUX_FOND.iter().any(|(k, _)| *k == self.niveau_fond) {
            self.niveau_fond = def.niveau_fond;
        }
        if !POSITIONS_ONGLETS
            .iter()
            .any(|(k, _)| *k == self.position_onglets)
        {
            self.position_onglets = def.position_onglets;
        }
        if !STYLES_ONGLETS.iter().any(|(k, _)| *k == self.style_onglets) {
            self.style_onglets = def.style_onglets;
        }
        if !matches!(self.curseur_forme.as_str(), "ibeam" | "block" | "underline") {
            self.curseur_forme = def.curseur_forme;
        }
        self.curseur_trail_duree = if self.curseur_trail_duree.is_finite() {
            (self.curseur_trail_duree.clamp(0.06, 0.45) * 100.0).round() / 100.0
        } else {
            def.curseur_trail_duree
        };
        self.curseur_trail_seuil = self.curseur_trail_seuil.clamp(1, 6);
        self.scrollback = if self.scrollback == -1 {
            -1
        } else {
            self.scrollback.clamp(500, 200_000)
        };
        self.onglets_longueur_max = self.onglets_longueur_max.clamp(8, 60);
    }
}

pub fn config_path() -> PathBuf {
    let base = std::env::var_os("XDG_CONFIG_HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| home_dir().join(".config"));
    base.join("basti-term").join("reglages.json")
}

pub fn fish_config_path() -> PathBuf {
    let base = std::env::var_os("XDG_CONFIG_HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| home_dir().join(".config"));
    base.join("fish").join("config.fish")
}

pub fn home_dir() -> PathBuf {
    std::env::var_os("HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("/"))
}

type Listener = (u64, Box<dyn Fn(&Config)>);

#[derive(Clone)]
pub struct ConfigStore {
    inner: Rc<RefCell<StoreInner>>,
}

struct StoreInner {
    path: PathBuf,
    config: Config,
    next_id: u64,
    listeners: Vec<Listener>,
}

impl ConfigStore {
    pub fn load_default() -> Self {
        Self::load_from(config_path())
    }

    pub fn load_from(path: PathBuf) -> Self {
        let mut cfg = fs::read_to_string(&path)
            .ok()
            .and_then(|s| serde_json::from_str::<Config>(&s).ok())
            .unwrap_or_default();
        cfg.valider();
        Self {
            inner: Rc::new(RefCell::new(StoreInner {
                path,
                config: cfg,
                next_id: 1,
                listeners: Vec::new(),
            })),
        }
    }

    pub fn path(&self) -> PathBuf {
        self.inner.borrow().path.clone()
    }

    pub fn snapshot(&self) -> Config {
        self.inner.borrow().config.clone()
    }

    pub fn update(&self, mutate: impl FnOnce(&mut Config)) {
        let changed = {
            let mut inner = self.inner.borrow_mut();
            let prev = inner.config.clone();
            mutate(&mut inner.config);
            inner.config.valider();
            if inner.config == prev {
                None
            } else {
                let _ = write_atomic(&inner.path, &inner.config);
                Some(inner.config.clone())
            }
        };
        if let Some(cfg) = changed {
            self.notify(&cfg);
        }
    }

    pub fn reset(&self) {
        self.update(|c| *c = Config::default());
    }

    pub fn save_now(&self) {
        let inner = self.inner.borrow();
        let _ = write_atomic(&inner.path, &inner.config);
    }

    pub fn subscribe(&self, cb: impl Fn(&Config) + 'static) -> u64 {
        let mut inner = self.inner.borrow_mut();
        let id = inner.next_id;
        inner.next_id += 1;
        inner.listeners.push((id, Box::new(cb)));
        id
    }

    pub fn unsubscribe(&self, id: u64) {
        self.inner.borrow_mut().listeners.retain(|(i, _)| *i != id);
    }

    fn notify(&self, cfg: &Config) {
        let count = self.inner.borrow().listeners.len();
        for idx in 0..count {
            let cb_ptr: *const dyn Fn(&Config) = {
                let inner = self.inner.borrow();
                match inner.listeners.get(idx) {
                    Some((_, cb)) => &**cb as *const dyn Fn(&Config),
                    None => continue,
                }
            };
            unsafe { (*cb_ptr)(cfg) };
        }
    }
}

fn write_atomic(path: &Path, cfg: &Config) -> std::io::Result<()> {
    let dir = path.parent().unwrap_or_else(|| Path::new("."));
    fs::create_dir_all(dir)?;
    let _ = fs::set_permissions(dir, fs::Permissions::from_mode(0o700));

    let pid = std::process::id();
    let nanos = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0);
    let tmp = dir.join(format!(".reglages-{pid}-{nanos}.tmp"));

    let json = serde_json::to_string_pretty(cfg)
        .map_err(|e| std::io::Error::new(std::io::ErrorKind::InvalidData, e))?;

    let mut file = OpenOptions::new()
        .create_new(true)
        .write(true)
        .mode(0o600)
        .open(&tmp)?;
    file.write_all(json.as_bytes())?;
    file.write_all(b"\n")?;
    file.sync_all()?;
    drop(file);
    fs::rename(&tmp, path)?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_bornes_et_injection_police() {
        let mut cfg = Config {
            shell: "/bin/evil".into(),
            police: "Mono; } window { opacity: 0;".into(),
            taille_police: 200.0,
            opacite: -2.0,
            padding: 99,
            niveau_fond: "../../etc/passwd".into(),
            position_onglets: "gauche".into(),
            style_onglets: "invalide".into(),
            curseur_forme: "autre".into(),
            curseur_trail_duree: 9.0,
            curseur_trail_seuil: 0,
            scrollback: 999_999_999,
            ..Default::default()
        };
        cfg.valider();
        assert_eq!(cfg.shell, "fish");
        assert_eq!(cfg.police, "FiraCode Nerd Font Mono");
        assert_eq!(cfg.taille_police, 36.0);
        assert_eq!(cfg.opacite, 0.45);
        assert_eq!(cfg.padding, 28);
        assert_eq!(cfg.niveau_fond, "surface_container");
        assert_eq!(cfg.position_onglets, "haut");
        assert_eq!(cfg.style_onglets, "pilules");
        assert_eq!(cfg.curseur_forme, "ibeam");
        assert_eq!(cfg.curseur_trail_duree, 0.45);
        assert_eq!(cfg.curseur_trail_seuil, 1);
        assert_eq!(cfg.scrollback, 200_000);
    }

    #[test]
    fn test_ecriture_atomique_et_permissions() {
        let dir = std::env::temp_dir().join(format!("basti-term-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        let file = dir.join("reglages.json");
        let store = ConfigStore::load_from(file.clone());
        store.update(|c| c.opacite = 0.82);

        let dmode = fs::metadata(&dir).unwrap().permissions().mode() & 0o777;
        let fmode = fs::metadata(&file).unwrap().permissions().mode() & 0o777;
        assert_eq!(dmode, 0o700);
        assert_eq!(fmode, 0o600);

        let reloaded = ConfigStore::load_from(file);
        assert_eq!(reloaded.snapshot().opacite, 0.82);
        let _ = fs::remove_dir_all(&dir);
    }
}
