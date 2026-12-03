//! Pont Rust léger entre KWin / DBus système et basti-shell (~4 Mo RSS, 0 % CPU au repos).
//! - DBus session : org.basti.shell (/Shell) + org.kde.osdService (/org/kde/osdService)
//! - DBus session : état de verrouillage de l'écran
//! - DBus système : UDisks2 (clés USB / disques amovibles) + login1 PrepareForSleep
//! - Protocole JSON ligne par ligne sur stdout/stdin.
//!
//! L'état des fenêtres n'est accepté que de KWin : le shell agit sur ce qu'il reçoit (dont des PID à fermer).

use serde_json::{json, Value};
use std::collections::{HashMap, HashSet};
use std::env;
use std::fs;
use std::io::{self, BufRead, Write};
use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt};
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicI32, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::Duration;
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::{Connection, Proxy};
use zbus::fdo::{RequestNameFlags, RequestNameReply};
use zbus::interface;
use zbus::message::Header;
use zbus::names::BusName;
use zbus::zvariant::{OwnedObjectPath, OwnedValue, Value as ZValue};

const NOM_DBUS: &str = "org.basti.shell";
const NOM_OSD: &str = "org.kde.osdService";
const NOM_SCRIPT: &str = "basti-shell-pont";
const O_CLOEXEC: i32 = 0x80000;

static SIG_PIPE_WR: AtomicI32 = AtomicI32::new(-1);
static COMPTEUR_ACTION: AtomicU64 = AtomicU64::new(1);
static DEJA_NETTOYE: AtomicBool = AtomicBool::new(false);

extern "C" {
    fn pipe2(fds: *mut i32, flags: i32) -> i32;
    fn read(fd: i32, buf: *mut u8, count: usize) -> isize;
    fn write(fd: i32, buf: *const u8, count: usize) -> isize;
    fn signal(sig: i32, handler: extern "C" fn(i32)) -> usize;
    fn kill(pid: i32, sig: i32) -> i32;
}

extern "C" fn gerer_signal(_sig: i32) {
    let fd = SIG_PIPE_WR.load(Ordering::Relaxed);
    if fd >= 0 {
        let b: u8 = 1;
        unsafe {
            let _ = write(fd, &b as *const u8, 1);
        }
    }
}

#[derive(Default)]
struct EtatPartage {
    dernier_etat_brut: Option<String>,
    cache_icones: HashMap<String, u32>,
    /// fenêtres réduites par le bouton Bureau, à rendre au clic suivant
    reduites_bureau: Vec<String>,
}

type ActionsActives = Arc<Mutex<Vec<(String, PathBuf)>>>;

fn emettre_ligne(sortie: &Arc<Mutex<io::Stdout>>, ligne: &str) {
    if let Ok(mut out) = sortie.lock() {
        let _ = writeln!(out, "{ligne}");
        let _ = out.flush();
    }
}

/// Nom unique de la connexion qui possède `org.kde.KWin`.
type ProprietaireKWin = Arc<Mutex<Option<String>>>;

fn etat_recevable(expediteur: Option<&str>, kwin: Option<&str>, payload: &str) -> bool {
    kwin.is_some()
        && expediteur == kwin
        && !payload.contains('\n')
        && serde_json::from_str::<Value>(payload).is_ok_and(|v| v["type"] == "etat")
}

/// Les seuls panneaux qu'un appel D-Bus peut ouvrir : ceux des raccourcis de kwin_script.js.
const PANNEAUX: [&str; 7] = ["lanceur", "tableau", "reglages", "personnaliser", "pressepapiers", "capture", "copilot"];

struct ShellIface {
    kwin: ProprietaireKWin,
    etat: Arc<Mutex<EtatPartage>>,
    sortie: Arc<Mutex<io::Stdout>>,
}

#[interface(name = "org.basti.shell")]
impl ShellIface {
    fn etat(&self, #[zbus(header)] entete: Header<'_>, payload: &str) {
        let propre = payload.trim();
        let kwin = self.kwin.lock().ok().and_then(|k| k.clone());
        if !etat_recevable(entete.sender().map(|s| s.as_str()), kwin.as_deref(), propre) {
            eprintln!("basti-pont : état refusé, il ne vient pas de KWin ou n'est pas un état");
            return;
        }
        if let Ok(mut e) = self.etat.lock() {
            e.dernier_etat_brut = Some(propre.to_string());
        }
        emettre_ligne(&self.sortie, propre);
    }

    fn basculer(&self, panneau: &str) {
        if !PANNEAUX.contains(&panneau) {
            eprintln!("basti-pont : panneau inconnu refusé");
            return;
        }
        emettre_ligne(
            &self.sortie,
            &json!({ "type": "basculer", "panneau": panneau }).to_string(),
        );
    }

    fn renvoyer(&self) {
        let copie = self
            .etat
            .lock()
            .ok()
            .and_then(|e| e.dernier_etat_brut.clone());
        if let Some(ligne) = copie {
            emettre_ligne(&self.sortie, &ligne);
        }
    }

    fn lanceur(&self) {
        self.basculer("lanceur");
    }

    fn tableau(&self) {
        self.basculer("tableau");
    }

    fn reglages(&self) {
        self.basculer("reglages");
    }
}

struct OsdIface {
    sortie: Arc<Mutex<io::Stdout>>,
}

impl OsdIface {
    fn envoyer(&self, icone: &str, valeur: f64, texte: &str) {
        emettre_ligne(
            &self.sortie,
            &json!({ "type": "osd", "icone": icone, "valeur": valeur, "texte": texte }).to_string(),
        );
    }
}

fn map_icone_osd(icon: &str) -> &'static str {
    if icon.contains("brightness") {
        "brightness_6"
    } else if icon.contains("keyboard") || icon.contains("input-keyboard") {
        "keyboard"
    } else if icon.contains("touchpad") {
        if icon.contains("disable") || icon.contains("off") {
            "do_not_touch"
        } else {
            "touch_app"
        }
    } else if icon.contains("audio-volume-muted") || icon.contains("muted") {
        "volume_off"
    } else if icon.contains("audio-volume") {
        "volume_up"
    } else if icon.contains("microphone") {
        if icon.contains("muted") || icon.contains("off") {
            "mic_off"
        } else {
            "mic"
        }
    } else if icon.contains("battery") || icon.contains("power") {
        "bolt"
    } else if icon.contains("wifi") || icon.contains("network") {
        "wifi"
    } else if icon.contains("bluetooth") {
        "bluetooth"
    } else {
        "info"
    }
}

#[interface(name = "org.kde.osdService")]
impl OsdIface {
    #[zbus(name = "brightnessChanged")]
    fn brightness_changed(&self, percent: i32) {
        let p = percent.clamp(0, 100);
        self.envoyer("brightness_6", p as f64 / 100.0, &format!("{p} %"));
    }

    #[zbus(name = "keyboardBrightnessChanged")]
    fn keyboard_brightness_changed(&self, percent: i32) {
        let p = percent.clamp(0, 100);
        self.envoyer("keyboard", p as f64 / 100.0, &format!("Clavier {p} %"));
    }

    #[zbus(name = "touchpadEnabledChanged")]
    fn touchpad_enabled_changed(&self, enabled: bool) {
        self.envoyer(
            if enabled { "touch_app" } else { "do_not_touch" },
            if enabled { 1.0 } else { 0.0 },
            if enabled { "Pavé actif" } else { "Pavé coupé" },
        );
    }

    #[zbus(name = "kbdLayoutChanged")]
    fn kbd_layout_changed(&self, layout: &str) {
        self.envoyer("keyboard", -1.0, layout);
    }

    #[zbus(name = "showText")]
    fn show_text(&self, icon: &str, text: &str) {
        self.envoyer(map_icone_osd(icon), -1.0, text);
    }

    #[zbus(name = "mediaPlayerVolumeChanged")]
    fn media_player_volume_changed(&self, percent: i32, _name: &str, _icon: &str) {
        let p = percent.clamp(0, 100);
        self.envoyer("volume_up", p as f64 / 100.0, &format!("{p} %"));
    }
}

fn script_charge(conn: &Connection, nom: &str) -> bool {
    conn.call_method(
        Some("org.kde.KWin"),
        "/Scripting",
        Some("org.kde.kwin.Scripting"),
        "isScriptLoaded",
        &(nom,),
    )
    .and_then(|m| m.body().deserialize::<bool>())
    .unwrap_or(false)
}

fn decharger_script(conn: &Connection, nom: &str) {
    let _ = conn.call_method(
        Some("org.kde.KWin"),
        "/Scripting",
        Some("org.kde.kwin.Scripting"),
        "unloadScript",
        &(nom,),
    );
}

fn charger_script(conn: &Connection, chemin: &str, nom: &str) -> bool {
    for _ in 0..20 {
        if !script_charge(conn, nom) {
            break;
        }
        decharger_script(conn, nom);
        thread::sleep(Duration::from_millis(50));
    }
    let ident = conn
        .call_method(
            Some("org.kde.KWin"),
            "/Scripting",
            Some("org.kde.kwin.Scripting"),
            "loadScript",
            &(chemin, nom),
        )
        .and_then(|m| m.body().deserialize::<i32>())
        .unwrap_or(-1);
    if ident < 0 {
        eprintln!("basti-pont : KWin refuse de charger {nom}");
        return false;
    }
    conn.call_method(
        Some("org.kde.KWin"),
        format!("/Scripting/Script{ident}"),
        Some("org.kde.kwin.Script"),
        "run",
        &(),
    )
    .is_ok()
}

fn charger_script_avec_reessai(conn: &Connection, chemin: &str, nom: &str) -> bool {
    for tentative in 0..10 {
        if charger_script(conn, chemin, nom) {
            return true;
        }
        thread::sleep(Duration::from_millis(300 + tentative * 150));
    }
    false
}

fn ecrire_script_prive(nom: &str, code: &str) -> io::Result<PathBuf> {
    let execution = env::var_os("XDG_RUNTIME_DIR")
        .ok_or_else(|| io::Error::new(io::ErrorKind::NotFound, "XDG_RUNTIME_DIR absente"))?;
    let dossier = PathBuf::from(execution).join("basti-pont");
    fs::DirBuilder::new().recursive(true).mode(0o700).create(&dossier)?;
    let chemin = dossier.join(format!("{nom}.js"));
    let _ = fs::remove_file(&chemin); // reste d'un pont qui avait le même PID
    fs::OpenOptions::new().write(true).create_new(true).mode(0o600).open(&chemin)?.write_all(code.as_bytes())?;
    Ok(chemin)
}

fn executer_une_fois(conn: &Connection, actions: &ActionsActives, code: &str) {
    let seq = COMPTEUR_ACTION.fetch_add(1, Ordering::Relaxed);
    let nom = format!("basti-shell-action-{}-{seq}", std::process::id());
    let chemin = match ecrire_script_prive(&nom, code) {
        Ok(chemin) => chemin,
        Err(e) => {
            eprintln!("basti-pont : script d'action non écrit : {e}");
            return;
        }
    };
    if let Ok(mut liste) = actions.lock() {
        liste.push((nom.clone(), chemin.clone()));
    }
    let chemin_str = chemin.to_string_lossy().to_string();
    let _ = charger_script(conn, &chemin_str, &nom);
    let conn_clone = conn.clone();
    let actions_clone = Arc::clone(actions);
    thread::spawn(move || {
        thread::sleep(Duration::from_millis(450));
        decharger_script(&conn_clone, &nom);
        let _ = fs::remove_file(&chemin);
        if let Ok(mut liste) = actions_clone.lock() {
            liste.retain(|(n, _)| n != &nom);
        }
    });
}

fn bureaux_dbus<B: serde::Serialize + zbus::zvariant::DynamicType>(
    conn: &Connection,
    methode: &str,
    body: &B,
) {
    if let Err(e) = conn.call_method(
        Some("org.kde.KWin"),
        "/VirtualDesktopManager",
        Some("org.kde.KWin.VirtualDesktopManager"),
        methode,
        body,
    ) {
        eprintln!("basti-pont : {methode} a échoué : {e}");
    }
}

fn changer_bureau_dbus(conn: &Connection, id: &str) -> bool {
    conn.call_method(
        Some("org.kde.KWin"),
        "/VirtualDesktopManager",
        Some("org.freedesktop.DBus.Properties"),
        "Set",
        &(
            "org.kde.KWin.VirtualDesktopManager",
            "current",
            ZValue::from(id),
        ),
    )
    .is_ok()
}

fn tuer_pid(pid: i32, sig: i32) {
    if pid <= 1 {
        return;
    }
    unsafe {
        let _ = kill(pid, sig);
    }
}

fn pid_vivant(pid: u32) -> bool {
    if pid <= 1 {
        return false;
    }
    let Ok(stat) = fs::read_to_string(format!("/proc/{pid}/stat")) else {
        return false;
    };
    // État juste après le dernier ')' : 'Z' = zombie
    stat.rfind(')')
        .and_then(|i| stat.as_bytes().get(i + 2))
        .map(|&b| b != b'Z')
        .unwrap_or(false)
}

fn pid_de_l_icone(etat: &Arc<Mutex<EtatPartage>>, ident: &str) -> Option<u32> {
    if let Ok(e) = etat.lock() {
        if let Some(&pid) = e.cache_icones.get(ident) {
            if pid_vivant(pid) {
                return Some(pid);
            }
        }
    }

    // Connexion dédiée à timeout court (500 ms) pour ne jamais rester bloqué 25 s sur une appli figée
    let conn = zbus::blocking::connection::Builder::session()
        .ok()?
        .method_timeout(Duration::from_millis(500))
        .build()
        .ok()?;

    let items: Vec<String> = conn
        .call_method(
            Some("org.kde.StatusNotifierWatcher"),
            "/StatusNotifierWatcher",
            Some("org.freedesktop.DBus.Properties"),
            "Get",
            &(
                "org.kde.StatusNotifierWatcher",
                "RegisteredStatusNotifierItems",
            ),
        )
        .ok()?
        .body()
        .deserialize::<OwnedValue>()
        .ok()?
        .try_into()
        .ok()?;

    let dbus = DBusProxy::new(&conn).ok()?;
    for item in items {
        let (service, chemin) = match item.find('/') {
            Some(i) => (&item[..i], &item[i..]),
            None => (item.as_str(), "/StatusNotifierItem"),
        };
        let item_id: Option<String> = conn
            .call_method(
                Some(service),
                chemin,
                Some("org.freedesktop.DBus.Properties"),
                "Get",
                &("org.kde.StatusNotifierItem", "Id"),
            )
            .ok()
            .and_then(|m| m.body().deserialize::<OwnedValue>().ok())
            .and_then(|v| String::try_from(v).ok());
        if item_id.as_deref() == Some(ident) {
            if let Ok(bus_name) = BusName::try_from(service) {
                if let Ok(pid) = dbus.get_connection_unix_process_id(bus_name) {
                    if let Ok(mut e) = etat.lock() {
                        e.cache_icones.insert(ident.to_string(), pid);
                    }
                    return Some(pid);
                }
            }
        }
    }
    None
}

// --- UDisks2 : périphériques amovibles (clés USB / disques externes) ---

type ObjetsUdisks = HashMap<OwnedObjectPath, HashMap<String, HashMap<String, OwnedValue>>>;

fn lister_disques_amovibles(sys: &Connection) -> Vec<Value> {
    let Ok(msg) = sys.call_method(
        Some("org.freedesktop.UDisks2"),
        "/org/freedesktop/UDisks2",
        Some("org.freedesktop.DBus.ObjectManager"),
        "GetManagedObjects",
        &(),
    ) else {
        return Vec::new();
    };
    let Ok(objets) = msg.body().deserialize::<ObjetsUdisks>() else {
        return Vec::new();
    };

    let mut drives_amovibles: HashMap<String, String> = HashMap::new();
    for (chemin, ifaces) in &objets {
        if let Some(drive) = ifaces.get("org.freedesktop.UDisks2.Drive") {
            let amovible = drive
                .get("Removable")
                .and_then(|v| bool::try_from(v).ok())
                .unwrap_or(false);
            let bus = drive
                .get("ConnectionBus")
                .and_then(|v| String::try_from(v.clone()).ok())
                .unwrap_or_default();
            if amovible || bus == "usb" || bus == "sdio" {
                let modele = drive
                    .get("Model")
                    .and_then(|v| String::try_from(v.clone()).ok())
                    .unwrap_or_default();
                let marque = drive
                    .get("Vendor")
                    .and_then(|v| String::try_from(v.clone()).ok())
                    .unwrap_or_default();
                let nom = format!("{} {}", marque.trim(), modele.trim()).trim().to_string();
                drives_amovibles.insert(chemin.to_string(), nom);
            }
        }
    }

    let mut resultat = Vec::new();
    for (chemin, ifaces) in &objets {
        let Some(fs_iface) = ifaces.get("org.freedesktop.UDisks2.Filesystem") else {
            continue;
        };
        let Some(blk) = ifaces.get("org.freedesktop.UDisks2.Block") else {
            continue;
        };
        if blk
            .get("HintIgnore")
            .and_then(|v| bool::try_from(v).ok())
            .unwrap_or(false)
        {
            continue;
        }
        let drive_path = blk
            .get("Drive")
            .and_then(|v| OwnedObjectPath::try_from(v.clone()).ok())
            .map(|p| p.to_string())
            .unwrap_or_default();
        let Some(nom_drive) = drives_amovibles.get(&drive_path) else {
            continue;
        };
        let label = blk
            .get("IdLabel")
            .and_then(|v| String::try_from(v.clone()).ok())
            .unwrap_or_default();
        let taille = blk
            .get("Size")
            .and_then(|v| u64::try_from(v).ok())
            .unwrap_or(0);
        let monte = fs_iface
            .get("MountPoints")
            .and_then(|v| Vec::<Vec<u8>>::try_from(v.clone()).ok())
            .and_then(|pts| pts.into_iter().next())
            .map(|bytes| {
                let slice = bytes.strip_suffix(&[0]).unwrap_or(&bytes);
                String::from_utf8_lossy(slice).to_string()
            })
            .unwrap_or_default();
        let nom = if !label.trim().is_empty() {
            label.trim().to_string()
        } else if !nom_drive.is_empty() {
            nom_drive.clone()
        } else {
            "Volume USB".to_string()
        };
        resultat.push(json!({
            "objet": chemin.to_string(),
            "nom": nom,
            "taille": taille,
            "monte": monte
        }));
    }
    resultat
}

fn lancer_surveillance_udisks(sortie: Arc<Mutex<io::Stdout>>) {
    thread::spawn(move || {
        let Ok(sys) = Connection::system() else {
            return;
        };
        let init = lister_disques_amovibles(&sys);
        let mut connus: HashSet<String> = init
            .iter()
            .filter_map(|d| d.get("objet").and_then(Value::as_str).map(String::from))
            .collect();

        let Ok(proxy) = Proxy::new(
            &sys,
            "org.freedesktop.UDisks2",
            "/org/freedesktop/UDisks2",
            "org.freedesktop.DBus.ObjectManager",
        ) else {
            return;
        };
        let Ok(mut signaux) = proxy.receive_all_signals() else {
            return;
        };
        for _sig in &mut signaux {
            thread::sleep(Duration::from_millis(250));
            let liste = lister_disques_amovibles(&sys);
            for d in &liste {
                if let Some(obj) = d.get("objet").and_then(Value::as_str) {
                    if !connus.contains(obj) {
                        emettre_ligne(
                            &sortie,
                            &json!({ "type": "disqueInsere", "disque": d }).to_string(),
                        );
                    }
                }
            }
            connus = liste
                .iter()
                .filter_map(|d| d.get("objet").and_then(Value::as_str).map(String::from))
                .collect();
        }
    });
}

/// « Montrer le bureau » : les scripts de KWin ne le disent pas, seul son objet D-Bus le publie.
fn suivre_bureau_affiche(conn: Connection, sortie: Arc<Mutex<io::Stdout>>) {
    thread::spawn(move || {
        let Ok(proxy) = Proxy::new(&conn, "org.kde.KWin", "/KWin", "org.kde.KWin") else {
            return;
        };
        let Ok(flux) = proxy.receive_signal("showingDesktopChanged") else {
            return;
        };
        let dire = |actif: bool| emettre_ligne(&sortie, &json!({ "type": "bureauAffiche", "actif": actif }).to_string());
        if let Ok(actif) = proxy.get_property::<bool>("showingDesktop") {
            dire(actif);
        }
        for signal in flux {
            if let Ok(actif) = signal.body().deserialize::<bool>() {
                dire(actif);
            }
        }
    });
}

/// L'effet « vue d'ensemble » est-il à l'écran ? KWin n'annonce pas ce changement : il faut le lui demander.
fn apercu_ouvert(conn: &Connection) -> bool {
    conn.call_method(Some("org.kde.KWin"), "/Effects", Some("org.freedesktop.DBus.Properties"), "Get",
                     &("org.kde.kwin.Effects", "activeEffects"))
        .ok()
        .and_then(|reponse| reponse.body().deserialize::<OwnedValue>().ok())
        .and_then(|valeur| Vec::<String>::try_from(valeur).ok())
        .is_some_and(|effets| effets.iter().any(|e| e == "overview"))
}

/// Vue d'ensemble : le fond y est visible. Son raccourci réveille la surveillance, qui ne relit l'état que
/// tant qu'elle reste ouverte. Une ouverture par un coin d'écran n'est pas vue.
fn suivre_apercu(conn: Connection, sortie: Arc<Mutex<io::Stdout>>) {
    thread::spawn(move || {
        let Ok(proxy) = Proxy::new(&conn, "org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component") else {
            return;
        };
        let Ok(flux) = proxy.receive_signal("globalShortcutPressed") else {
            return;
        };
        let dire = |actif: bool| emettre_ligne(&sortie, &json!({ "type": "apercu", "actif": actif }).to_string());
        for signal in flux {
            let Ok((_, raccourci, _)) = signal.body().deserialize::<(String, String, i64)>() else {
                continue;
            };
            if raccourci != "Overview" && raccourci != "Grid View" {
                continue;
            }
            thread::sleep(Duration::from_millis(150));
            if !apercu_ouvert(&conn) {
                continue;
            }
            dire(true);
            while apercu_ouvert(&conn) {
                thread::sleep(Duration::from_millis(400));
            }
            dire(false);
        }
    });
}

/// Signale le verrouillage de l'écran : le shell arrête alors ce que personne ne voit.
fn suivre_verrou(conn: Connection, sortie: Arc<Mutex<io::Stdout>>) {
    thread::spawn(move || {
        let Ok(proxy) = Proxy::new(&conn, "org.freedesktop.ScreenSaver", "/org/freedesktop/ScreenSaver", "org.freedesktop.ScreenSaver") else {
            return;
        };
        let Ok(flux) = proxy.receive_signal("ActiveChanged") else {
            return;
        };
        let dire = |actif: bool| emettre_ligne(&sortie, &json!({ "type": "verrou", "actif": actif }).to_string());
        if let Ok(actif) = proxy.call::<_, _, bool>("GetActive", &()) {
            dire(actif);
        }
        for signal in flux {
            if let Ok(actif) = signal.body().deserialize::<bool>() {
                dire(actif);
            }
        }
    });
}

/// Fenêtres non réduites du bureau courant, d'après le dernier état reçu de KWin.
fn fenetres_visibles(etat: &str) -> Vec<String> {
    let Ok(v) = serde_json::from_str::<Value>(etat) else {
        return Vec::new();
    };
    let bureau = v["bureau"].as_str().unwrap_or("");
    v["fenetres"]
        .as_array()
        .into_iter()
        .flatten()
        .filter(|f| {
            f["reduite"] != true
                && f["bureaux"].as_array().is_none_or(|b| b.is_empty() || b.iter().any(|x| x.as_str() == Some(bureau)))
        })
        .filter_map(|f| f["id"].as_str().map(String::from))
        .collect()
}

fn traiter_commande(
    conn: &Connection,
    etat: &Arc<Mutex<EtatPartage>>,
    actions: &ActionsActives,
    ligne: &str,
) {
    let Ok(c) = serde_json::from_str::<Value>(ligne) else {
        return;
    };
    let Some(cmd) = c.get("cmd").and_then(Value::as_str) else {
        return;
    };
    let id_brut = c.get("id").and_then(Value::as_str).unwrap_or("");
    let id_js = serde_json::to_string(id_brut).unwrap_or_else(|_| "\"\"".to_string());

    match cmd {
        "quitterIcone" | "tuerIcone" => {
            let sig = if cmd == "quitterIcone" { 15 } else { 9 };
            let ident = id_brut.to_string();
            let etat_clone = Arc::clone(etat);
            thread::spawn(move || {
                if let Some(pid) = pid_de_l_icone(&etat_clone, &ident) {
                    tuer_pid(pid as i32, sig);
                    // gardé après « quitter » : une appli figée ne dirait plus son identité au « forcer » suivant
                    if sig == 9 {
                        if let Ok(mut e) = etat_clone.lock() {
                            e.cache_icones.remove(&ident);
                        }
                    }
                }
            });
        }
        "creerBureau" => {
            let pos = c.get("position").and_then(Value::as_u64).unwrap_or(999) as u32;
            let nom = c.get("nom").and_then(Value::as_str).unwrap_or("");
            bureaux_dbus(conn, "createDesktop", &(pos, nom));
        }
        "supprimerBureau" => bureaux_dbus(conn, "removeDesktop", &(id_brut,)),
        "renommerBureau" => {
            let nom = c.get("nom").and_then(Value::as_str).unwrap_or("");
            bureaux_dbus(conn, "setDesktopName", &(id_brut, nom));
        }
        "tuer" => {
            if let Some(pid) = c.get("pid").and_then(Value::as_i64).and_then(|p| i32::try_from(p).ok()) {
                tuer_pid(pid, 9);
            }
        }
        "versBureau" => {
            let bureau = serde_json::to_string(
                c.get("bureau").and_then(Value::as_str).unwrap_or(""),
            )
            .unwrap_or_else(|_| "\"\"".to_string());
            let code = format!(
                "var w = workspace.windowList().filter(function (w) {{ return w.internalId.toString() == {id_js}; }})[0];\
                 var d = workspace.desktops.filter(function (d) {{ return d.id == {bureau}; }})[0];\
                 if (w && d) w.desktops = [d];"
            );
            executer_une_fois(conn, actions, &code);
        }
        "montrerBureau" => {
            // Les fenêtres sont réduites une à une, pas écartées par « Afficher le bureau » de KWin : celui-ci les
            // rend toutes dès qu'une fenêtre apparaît, alors qu'un dossier ouvert depuis le bureau doit y rester seul.
            let brut = etat.lock().ok().and_then(|e| e.dernier_etat_brut.clone());
            let visibles = brut.as_deref().map(fenetres_visibles).unwrap_or_default();
            let reduire = !visibles.is_empty();
            let ids = if let Ok(mut e) = etat.lock() {
                if visibles.is_empty() {
                    std::mem::take(&mut e.reduites_bureau)
                } else {
                    e.reduites_bureau.extend(visibles.iter().cloned());
                    visibles
                }
            } else {
                return;
            };
            if ids.is_empty() {
                return;
            }
            let liste = serde_json::to_string(&ids).unwrap_or_else(|_| "[]".to_string());
            let code = format!(
                "var ids = {liste};\
                 workspace.windowList().forEach(function (w) {{ if (ids.indexOf(w.internalId.toString()) >= 0) w.minimized = {reduire}; }});"
            );
            executer_une_fois(conn, actions, &code);
        }
        "bureau" => {
            if !changer_bureau_dbus(conn, id_brut) {
                let code = format!(
                    "var d = workspace.desktops.filter(function (d) {{ return d.id == {id_js}; }})[0];\
                     if (d) workspace.currentDesktop = d;"
                );
                executer_une_fois(conn, actions, &code);
            }
        }
        _ => {
            let action = match cmd {
                "activer" => "w.minimized = false; workspace.activeWindow = w;",
                "fermer" => "w.closeWindow();",
                "reduire" => "w.minimized = !w.minimized;",
                "agrandir" => "if (w.output && w.output.geometry) { var m = !(w.width >= w.output.geometry.width - 2); w.setMaximize(m, m); }",
                "pleinEcran" => "w.fullScreen = !w.fullScreen;",
                "dessus" => "w.keepAbove = !w.keepAbove;",
                "tousBureaux" => "w.onAllDesktops = !w.onAllDesktops;",
                _ => return,
            };
            let code = format!(
                "var w = workspace.windowList().filter(function (w) {{ return w.internalId.toString() == {id_js}; }})[0];\
                 if (w) {{ {action} }}"
            );
            executer_une_fois(conn, actions, &code);
        }
    }
}

fn est_proprietaire(conn: &Connection) -> bool {
    let Some(moi) = conn.unique_name() else {
        return false;
    };
    let Ok(dbus) = DBusProxy::new(conn) else {
        return false;
    };
    let Ok(nom) = BusName::try_from(NOM_DBUS) else {
        return false;
    };
    match dbus.get_name_owner(nom) {
        Ok(prop) => prop.as_str() == moi.as_str(),
        Err(_) => false,
    }
}

fn nettoyer_actions(conn: &Connection, actions: &ActionsActives) {
    if let Ok(mut liste) = actions.lock() {
        for (nom, chemin) in liste.drain(..) {
            decharger_script(conn, &nom);
            let _ = fs::remove_file(&chemin);
        }
    }
}

fn nettoyer(conn: &Connection, possede: &AtomicBool, actions: &ActionsActives) {
    if DEJA_NETTOYE.swap(true, Ordering::SeqCst) {
        return;
    }
    nettoyer_actions(conn, actions);
    if possede.load(Ordering::SeqCst) && est_proprietaire(conn) {
        decharger_script(conn, NOM_SCRIPT);
    }
}

fn chemin_script() -> String {
    if let Some(arg) = env::args().nth(1) {
        return arg;
    }
    let mut p = env::current_exe().unwrap_or_else(|_| PathBuf::from("."));
    for _ in 0..4 {
        p.pop();
    }
    p.push("kwin_script.js");
    p.to_string_lossy().to_string()
}

fn main() {
    let script = chemin_script();
    let etat = Arc::new(Mutex::new(EtatPartage::default()));
    let sortie = Arc::new(Mutex::new(io::stdout()));
    let possede = Arc::new(AtomicBool::new(false));
    let actions: ActionsActives = Arc::new(Mutex::new(Vec::new()));

    let conn = match Connection::session() {
        Ok(c) => c,
        Err(e) => {
            eprintln!("basti-pont : connexion DBus impossible : {e}");
            std::process::exit(1);
        }
    };

    // abonnement avant la première lecture : un redémarrage de KWin entre les deux ne peut pas échapper
    let kwin: ProprietaireKWin = Arc::new(Mutex::new(None));
    let (changements_kwin, bus) = match DBusProxy::new(&conn).and_then(|bus| {
        let flux = bus.receive_name_owner_changed_with_args(&[(0, "org.kde.KWin")])?;
        Ok((flux, bus))
    }) {
        Ok(ouverts) => ouverts,
        Err(e) => {
            eprintln!("basti-pont : suivi de KWin impossible : {e}");
            std::process::exit(1);
        }
    };
    if let (Ok(nom), Ok(mut k)) = (BusName::try_from("org.kde.KWin"), kwin.lock()) {
        *k = bus.get_name_owner(nom).ok().map(|n| n.to_string());
    }

    let iface = ShellIface {
        kwin: Arc::clone(&kwin),
        etat: Arc::clone(&etat),
        sortie: Arc::clone(&sortie),
    };
    if let Err(e) = conn.object_server().at("/Shell", iface) {
        eprintln!("basti-pont : enregistrement /Shell impossible : {e}");
        std::process::exit(1);
    }

    // Récepteur OSD KDE natif (luminosité écran/clavier, pavé tactile, disposition clavier)
    let osd_iface = OsdIface {
        sortie: Arc::clone(&sortie),
    };
    if conn.object_server().at("/org/kde/osdService", osd_iface).is_ok() {
        let flags_osd = RequestNameFlags::AllowReplacement | RequestNameFlags::ReplaceExisting;
        let _ = conn.request_name_with_flags(NOM_OSD, flags_osd);
    }

    // S'abonner à NameLost avant request_name pour éviter toute course au rechargement
    if let Ok(dbus_watch) = DBusProxy::new(&conn) {
        if let Ok(mut flux) = dbus_watch.receive_name_lost() {
            let possede_watch = Arc::clone(&possede);
            let conn_watch = conn.clone();
            let actions_watch = Arc::clone(&actions);
            thread::spawn(move || {
                for sig in &mut flux {
                    if let Ok(args) = sig.args() {
                        if args.name().as_str() == NOM_DBUS {
                            possede_watch.store(false, Ordering::SeqCst);
                            nettoyer_actions(&conn_watch, &actions_watch);
                            std::process::exit(0);
                        }
                    }
                }
            });
        }
    }

    let flags = RequestNameFlags::AllowReplacement | RequestNameFlags::ReplaceExisting;
    match conn.request_name_with_flags(NOM_DBUS, flags) {
        Ok(RequestNameReply::PrimaryOwner | RequestNameReply::AlreadyOwner) => {
            possede.store(true, Ordering::SeqCst);
        }
        Ok(autre) => {
            eprintln!("basti-pont : nom DBus {NOM_DBUS} non obtenu ({autre:?})");
            std::process::exit(1);
        }
        Err(e) => {
            eprintln!("basti-pont : nom DBus {NOM_DBUS} refusé : {e}");
            std::process::exit(1);
        }
    }

    // Self-pipe CLOEXEC pour intercepter SIGTERM/SIGINT sans aucun réveil CPU (read bloquant)
    let mut fds = [-1i32; 2];
    if unsafe { pipe2(fds.as_mut_ptr(), O_CLOEXEC) } == 0 {
        SIG_PIPE_WR.store(fds[1], Ordering::SeqCst);
        unsafe {
            signal(15, gerer_signal);
            signal(2, gerer_signal);
        }
        let conn_sig = conn.clone();
        let possede_sig = Arc::clone(&possede);
        let actions_sig = Arc::clone(&actions);
        let rd = fds[0];
        thread::spawn(move || {
            let mut b = 0u8;
            let _ = unsafe { read(rd, &mut b as *mut u8, 1) };
            nettoyer(&conn_sig, &possede_sig, &actions_sig);
            std::process::exit(0);
        });
    }

    if !charger_script_avec_reessai(&conn, &script, NOM_SCRIPT) {
        // sans script la barre resterait vide : sortir pour que services/Kwin.qml relance le pont
        eprintln!("basti-pont : impossible de charger {NOM_SCRIPT} après réessais");
        std::process::exit(1);
    }

    // Rechargement automatique si KWin redémarre : noter son nouveau nom puis recharger le script
    {
        let conn_kwin = conn.clone();
        let script_kwin = script.clone();
        let possede_kwin = Arc::clone(&possede);
        let kwin_suivi = Arc::clone(&kwin);
        thread::spawn(move || {
            for sig in changements_kwin {
                let Ok(args) = sig.args() else { continue };
                let nouveau = args.new_owner().as_ref().map(|n| n.to_string());
                let present = nouveau.is_some();
                if let Ok(mut k) = kwin_suivi.lock() {
                    *k = nouveau;
                }
                if present && possede_kwin.load(Ordering::SeqCst) {
                    thread::sleep(Duration::from_millis(450));
                    let _ = charger_script_avec_reessai(&conn_kwin, &script_kwin, NOM_SCRIPT);
                }
            }
        });
    }

    // Vérification au réveil de veille (PrepareForSleep(false))
    {
        let conn_veille = conn.clone();
        let script_veille = script.clone();
        let possede_veille = Arc::clone(&possede);
        thread::spawn(move || {
            let Ok(sys) = Connection::system() else {
                return;
            };
            let Ok(proxy) = Proxy::new(
                &sys,
                "org.freedesktop.login1",
                "/org/freedesktop/login1",
                "org.freedesktop.login1.Manager",
            ) else {
                return;
            };
            let Ok(mut flux) = proxy.receive_signal("PrepareForSleep") else {
                return;
            };
            for sig in &mut flux {
                if let Ok(en_veille) = sig.body().deserialize::<bool>() {
                    if !en_veille && possede_veille.load(Ordering::SeqCst) {
                        thread::sleep(Duration::from_millis(800));
                        if !script_charge(&conn_veille, NOM_SCRIPT) {
                            let _ = charger_script_avec_reessai(&conn_veille, &script_veille, NOM_SCRIPT);
                        }
                    }
                }
            }
        });
    }

    // Surveillance passive des clés USB / disques amovibles (UDisks2)
    lancer_surveillance_udisks(Arc::clone(&sortie));
    suivre_verrou(conn.clone(), Arc::clone(&sortie));
    suivre_bureau_affiche(conn.clone(), Arc::clone(&sortie));
    suivre_apercu(conn.clone(), Arc::clone(&sortie));

    let stdin = io::stdin();
    for ligne in stdin.lock().lines() {
        match ligne {
            Ok(l) if !l.trim().is_empty() => {
                traiter_commande(&conn, &etat, &actions, &l)
            }
            Ok(_) => {}
            Err(_) => break,
        }
    }

    nettoyer(&conn, &possede, &actions);
}

#[cfg(test)]
mod tests {
    use super::{etat_recevable, fenetres_visibles, PANNEAUX};

    const ETAT: &str = r#"{"type":"etat","fenetres":[]}"#;

    #[test]
    fn seul_kwin_envoie_l_etat() {
        assert!(etat_recevable(Some(":1.34"), Some(":1.34"), ETAT));
        assert!(!etat_recevable(Some(":1.99"), Some(":1.34"), ETAT));
        assert!(!etat_recevable(None, None, ETAT));
    }

    #[test]
    fn kwin_ne_peut_envoyer_qu_un_etat() {
        for payload in [r#"{"type":"disqueErreur","message":"x"}"#, "pas du json", "{\"type\":\"etat\"}\n{}", ""] {
            assert!(!etat_recevable(Some(":1.34"), Some(":1.34"), payload), "{payload}");
        }
    }

    #[test]
    fn les_raccourcis_de_kwin_ouvrent_des_panneaux_autorises() {
        let script = include_str!("../../kwin_script.js");
        for nom in script.split("panneau(\"").skip(1).filter_map(|r| r.split('"').next()) {
            assert!(PANNEAUX.contains(&nom), "{nom}");
        }
    }

    #[test]
    fn le_bouton_bureau_ne_reduit_que_les_fenetres_visibles_du_bureau_courant() {
        let etat = r#"{"type":"etat","bureau":"d1","fenetres":[
            {"id":"a","reduite":false,"bureaux":["d1"]},
            {"id":"b","reduite":true,"bureaux":["d1"]},
            {"id":"c","reduite":false,"bureaux":["d2"]},
            {"id":"d","reduite":false,"bureaux":[]}]}"#;
        assert_eq!(fenetres_visibles(etat), ["a", "d"]);
        assert!(fenetres_visibles("pas du json").is_empty());
    }
}
