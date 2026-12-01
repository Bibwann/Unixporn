//! Fond d'écran vidéo du Workshop Wallpaper Engine.
//! `liste` et `jouer` tournent chez l'utilisateur ; `rendu` ne tourne que dans le bac à sable.

mod bibliotheque;
mod mpv;
mod rendu;
mod restreint;

use std::os::fd::AsRawFd;
use std::os::unix::process::CommandExt;
use std::path::PathBuf;
use std::process::{Command, ExitCode};

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let resultat = match args.iter().map(String::as_str).collect::<Vec<_>>()[..] {
        ["liste"] => {
            println!("{}", bibliotheque::json(&bibliotheque::racine()));
            Ok(0)
        }
        ["jouer", id] => jouer(id),
        ["rendu"] => rendu::lancer("/fond.video").map(|()| 0),
        _ => Err("usage : basti-fond liste | jouer <id>".into()),
    };
    match resultat {
        Ok(code) => ExitCode::from(code),
        Err(e) => {
            eprintln!("basti-fond : {e}");
            ExitCode::FAILURE
        }
    }
}

fn variable(nom: &str) -> Result<String, String> {
    std::env::var(nom).map_err(|_| format!("{nom} absente"))
}

fn jouer(id: &str) -> Result<u8, String> {
    let fond = bibliotheque::lire(&bibliotheque::racine(), id).ok_or("fond vidéo introuvable ou refusé")?;
    let execution = PathBuf::from(variable("XDG_RUNTIME_DIR")?);
    let socket = restreint::ouvrir(&execution)?;
    let garde = socket.garde.as_raw_fd();
    // bwrap doit hériter de ce descripteur : sa fermeture retire le socket
    // SAFETY : descripteur ouvert, possédé par `socket` jusqu'à l'`exec`.
    if unsafe { libc::fcntl(garde, libc::F_SETFD, 0) } < 0 {
        return Err(std::io::Error::last_os_error().to_string());
    }
    let moi = std::env::current_exe().map_err(|e| e.to_string())?;

    // ni dossier personnel, ni D-Bus, ni son, ni réseau : le seul lien avec la session est un socket Wayland restreint
    let mut boite = Command::new("bwrap");
    boite.args(["--unshare-all", "--unshare-user", "--disable-userns", "--die-with-parent", "--new-session", "--clearenv"]);
    boite.arg("--sync-fd").arg(garde.to_string());
    boite.args(["--ro-bind", "/usr", "/usr", "--symlink", "usr/lib64", "/lib64", "--symlink", "usr/lib", "/lib"]);
    boite.args(["--proc", "/proc", "--dev", "/dev", "--dev-bind", "/dev/dri/renderD128", "/dev/dri/renderD128"]);
    for chemin in ["/sys/dev/char", "/sys/devices", "/etc/ld.so.cache", "/etc/alternatives"] {
        boite.args(["--ro-bind", chemin, chemin]);
    }
    boite.args(["--tmpfs", "/tmp", "--tmpfs", "/run"]);
    boite.arg("--ro-bind").arg(&fond.fichier).arg("/fond.video");
    boite.arg("--ro-bind").arg(moi).arg("/basti-fond");
    boite.arg("--ro-bind").arg(&socket.chemin).arg("/run/wayland");
    boite.args(["--setenv", "XDG_RUNTIME_DIR", "/run", "--setenv", "WAYLAND_DISPLAY", "wayland"]);
    boite.args(["/basti-fond", "rendu"]);
    // `exec` ne revient qu'en cas d'échec
    Err(format!("bwrap : {}", boite.exec()))
}
