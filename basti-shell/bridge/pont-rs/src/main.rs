//! Pont Rust léger entre KWin et basti-shell (remplace pont.py, ~3 Mo RSS).
//! Protocole identique : JSON ligne par ligne sur stdout/stdin, DBus org.basti.shell sur /Shell.

use serde_json::{json, Value};
use std::env;
use std::fs;
use std::io::{self, BufRead, Write};
use std::path::PathBuf;
use std::process::Command;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::{Duration, SystemTime, UNIX_EPOCH};
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::Connection;
use zbus::fdo::RequestNameFlags;
use zbus::interface;
use zbus::zvariant::OwnedValue;

const NOM_DBUS: &str = "org.basti.shell";
const NOM_SCRIPT: &str = "basti-shell-pont";

#[derive(Default)]
struct EtatPartage {
    dernier_etat: Option<Value>,
    reduites_bureau: Vec<String>,
}

struct ShellIface {
    etat: Arc<Mutex<EtatPartage>>,
    sortie: Arc<Mutex<io::Stdout>>,
}

impl ShellIface {
    fn emettre(&self, valeur: &Value) {
        if let Ok(mut out) = self.sortie.lock() {
            let _ = writeln!(out, "{}", valeur);
            let _ = out.flush();
        }
    }
}

#[interface(name = "org.basti.shell")]
impl ShellIface {
    fn etat(&self, payload: &str) {
        if let Ok(val) = serde_json::from_str::<Value>(payload) {
            if let Ok(mut e) = self.etat.lock() {
                e.dernier_etat = Some(val.clone());
            }
            self.emettre(&val);
        }
    }

    fn basculer(&self, panneau: &str) {
        self.emettre(&json!({ "type": "basculer", "panneau": panneau }));
    }

    fn renvoyer(&self) {
        let copie = self.etat.lock().ok().and_then(|e| e.dernier_etat.clone());
        if let Some(val) = copie {
            self.emettre(&val);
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

fn charger_script(conn: &Connection, chemin: &str, nom: &str) {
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
        return;
    }
    let _ = conn.call_method(
        Some("org.kde.KWin"),
        format!("/Scripting/Script{ident}"),
        Some("org.kde.kwin.Script"),
        "run",
        &(),
    );
}

fn executer_une_fois(conn: &Connection, code: &str) {
    let ts = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0);
    let chemin = env::temp_dir().join(format!("basti-pont-{}-{ts}.js", std::process::id()));
    if fs::write(&chemin, code).is_err() {
        return;
    }
    let chemin_str = chemin.to_string_lossy().to_string();
    charger_script(conn, &chemin_str, "basti-shell-action");
    let conn_clone = conn.clone();
    thread::spawn(move || {
        thread::sleep(Duration::from_millis(450));
        decharger_script(&conn_clone, "basti-shell-action");
        let _ = fs::remove_file(&chemin);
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

fn tuer_pid(pid: i32, sig: &str) {
    if pid <= 1 {
        return;
    }
    let _ = Command::new("/usr/bin/kill").args([sig, &pid.to_string()]).status();
}

fn pid_de_l_icone(conn: &Connection, ident: &str) -> Option<u32> {
    let items: Vec<String> = conn
        .call_method(
            Some("org.kde.StatusNotifierWatcher"),
            "/StatusNotifierWatcher",
            Some("org.freedesktop.DBus.Properties"),
            "Get",
            &("org.kde.StatusNotifierWatcher", "RegisteredStatusNotifierItems"),
        )
        .ok()?
        .body()
        .deserialize::<OwnedValue>()
        .ok()?
        .try_into()
        .ok()?;

    let dbus = DBusProxy::new(conn).ok()?;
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
            if let Ok(bus_name) = zbus::names::BusName::try_from(service) {
                return dbus.get_connection_unix_process_id(bus_name).ok();
            }
        }
    }
    None
}

fn traiter_commande(conn: &Connection, etat: &Arc<Mutex<EtatPartage>>, ligne: &str) {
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
            if let Some(pid) = pid_de_l_icone(conn, id_brut) {
                tuer_pid(pid as i32, if cmd == "quitterIcone" { "-15" } else { "-9" });
            }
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
            if let Some(pid) = c.get("pid").and_then(Value::as_i64) {
                tuer_pid(pid as i32, "-9");
            }
        }
        "versBureau" => {
            let bureau = serde_json::to_string(c.get("bureau").and_then(Value::as_str).unwrap_or(""))
                .unwrap_or_else(|_| "\"\"".to_string());
            let code = format!(
                "var w = workspace.windowList().filter(function (w) {{ return w.internalId.toString() == {id_js}; }})[0];\
                 var d = workspace.desktops.filter(function (d) {{ return d.id == {bureau}; }})[0];\
                 if (w && d) w.desktops = [d];"
            );
            executer_une_fois(conn, &code);
        }
        "montrerBureau" => {
            let mut guard = match etat.lock() {
                Ok(g) => g,
                Err(_) => return,
            };
            let (bureau_actuel, fenetres) = match &guard.dernier_etat {
                Some(v) => (
                    v.get("bureau").and_then(Value::as_str).unwrap_or("").to_string(),
                    v.get("fenetres").and_then(Value::as_array).cloned().unwrap_or_default(),
                ),
                None => (String::new(), Vec::new()),
            };
            let visibles: Vec<String> = fenetres
                .iter()
                .filter(|f| {
                    let bs = f.get("bureaux").and_then(Value::as_array);
                    let sur = match bs {
                        Some(arr) if !arr.is_empty() => arr.iter().any(|b| b.as_str() == Some(&bureau_actuel)),
                        _ => true,
                    };
                    sur && !f.get("reduite").and_then(Value::as_bool).unwrap_or(false)
                })
                .filter_map(|f| f.get("id").and_then(Value::as_str).map(String::from))
                .collect();

            if !visibles.is_empty() {
                let ids_js = serde_json::to_string(&visibles).unwrap_or_else(|_| "[]".to_string());
                guard.reduites_bureau = visibles;
                drop(guard);
                let code = format!(
                    "var ids = {ids_js}; workspace.windowList().forEach(function (w) {{\
                     if (ids.indexOf(w.internalId.toString()) >= 0) w.minimized = true; }});"
                );
                executer_une_fois(conn, &code);
            } else if !guard.reduites_bureau.is_empty() {
                let ids_js = serde_json::to_string(&guard.reduites_bureau).unwrap_or_else(|_| "[]".to_string());
                guard.reduites_bureau.clear();
                drop(guard);
                let code = format!(
                    "var ids = {ids_js}; workspace.windowList().forEach(function (w) {{\
                     if (ids.indexOf(w.internalId.toString()) >= 0) w.minimized = false; }});"
                );
                executer_une_fois(conn, &code);
            }
        }
        "bureau" => {
            let code = format!(
                "var d = workspace.desktops.filter(function (d) {{ return d.id == {id_js}; }})[0];\
                 if (d) workspace.currentDesktop = d;"
            );
            executer_une_fois(conn, &code);
        }
        _ => {
            let action = match cmd {
                "activer" => "w.minimized = false; workspace.activeWindow = w;",
                "fermer" => "w.closeWindow();",
                "reduire" => "w.minimized = !w.minimized;",
                "agrandir" => "w.setMaximize(!(w.width >= w.output.geometry.width - 2), !(w.width >= w.output.geometry.width - 2));",
                "pleinEcran" => "w.fullScreen = !w.fullScreen;",
                "dessus" => "w.keepAbove = !w.keepAbove;",
                "tousBureaux" => "w.onAllDesktops = !w.onAllDesktops;",
                _ => return,
            };
            let code = format!(
                "var w = workspace.windowList().filter(function (w) {{ return w.internalId.toString() == {id_js}; }})[0];\
                 if (w) {{ {action} }}"
            );
            executer_une_fois(conn, &code);
        }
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
    let possede = Arc::new(AtomicBool::new(true));

    let conn = match Connection::session() {
        Ok(c) => c,
        Err(e) => {
            eprintln!("basti-pont : connexion DBus impossible : {e}");
            std::process::exit(1);
        }
    };

    let iface = ShellIface {
        etat: Arc::clone(&etat),
        sortie: Arc::clone(&sortie),
    };
    if let Err(e) = conn.object_server().at("/Shell", iface) {
        eprintln!("basti-pont : enregistrement /Shell impossible : {e}");
        std::process::exit(1);
    }

    let flags = RequestNameFlags::AllowReplacement | RequestNameFlags::ReplaceExisting;
    if let Err(e) = conn.request_name_with_flags(NOM_DBUS, flags) {
        eprintln!("basti-pont : nom DBus {NOM_DBUS} refusé : {e}");
        std::process::exit(1);
    }

    // si un nouveau pont (rechargement du shell) prend le nom, on s'arrête sans décharger son script
    let possede_watch = Arc::clone(&possede);
    let conn_watch = conn.clone();
    thread::spawn(move || {
        if let Ok(dbus) = DBusProxy::new(&conn_watch) {
            if let Ok(mut flux) = dbus.receive_name_lost() {
                for sig in &mut flux {
                    if let Ok(args) = sig.args() {
                        if args.name().as_str() == NOM_DBUS {
                            possede_watch.store(false, Ordering::SeqCst);
                            std::process::exit(0);
                        }
                    }
                }
            }
        }
    });

    charger_script(&conn, &script, NOM_SCRIPT);

    let stdin = io::stdin();
    for ligne in stdin.lock().lines() {
        match ligne {
            Ok(l) if !l.trim().is_empty() => traiter_commande(&conn, &etat, &l),
            Ok(_) => {}
            Err(_) => break,
        }
    }

    if possede.load(Ordering::SeqCst) {
        decharger_script(&conn, NOM_SCRIPT);
    }
}
