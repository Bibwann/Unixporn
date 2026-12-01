//! La sélection Wayland, par `wl-paste` et `wl-copy`. Ce qu'elle contient vient de n'importe quelle appli :
//! chaque lecture a une taille et un délai maximaux.

use std::io::{self, Read, Write};
use std::process::{Command, Stdio};
use std::sync::mpsc::channel;
use std::thread;
use std::time::Duration;

const DELAI: Duration = Duration::from_secs(2);
const MAX_TYPES: usize = 16 * 1024;

/// `wl-paste --watch` branche aussi la nouvelle copie sur l'entrée standard. Personne d'autre ne la lisant,
/// une appli qui y écrit plus qu'un tube ne contient resterait bloquée et ne répondrait plus à nos lectures.
pub fn ecouler_entree() {
    let (fini, attente) = channel();
    thread::spawn(move || {
        let _ = io::copy(&mut io::stdin().lock(), &mut io::sink());
        let _ = fini.send(());
    });
    let _ = attente.recv_timeout(DELAI);
}

/// Contenu offert sous ce type ; rien s'il est vide, trop gros, ou si l'appli ne répond pas à temps.
pub fn lire(mime: &str, limite: usize) -> Option<Vec<u8>> {
    sortie(&["--no-newline", "--type", mime], limite)
}

pub fn types() -> Vec<String> {
    sortie(&["--list-types"], MAX_TYPES)
        .map(|octets| String::from_utf8_lossy(&octets).lines().map(|l| l.trim().to_owned()).filter(|l| !l.is_empty()).collect())
        .unwrap_or_default()
}

fn sortie(arguments: &[&str], limite: usize) -> Option<Vec<u8>> {
    let mut enfant = Command::new("wl-paste").args(arguments).stdout(Stdio::piped()).stderr(Stdio::null()).spawn().ok()?;
    let tube = enfant.stdout.take()?;
    let (envoi, reception) = channel();
    thread::spawn(move || {
        let mut octets = Vec::new();
        // un octet de plus que la limite suffit à reconnaître un contenu trop gros
        let lu = tube.take(limite as u64 + 1).read_to_end(&mut octets);
        let _ = envoi.send(lu.map(|_| octets));
    });
    match reception.recv_timeout(DELAI) {
        Ok(Ok(octets)) if octets.len() <= limite => {
            (enfant.wait().ok()?.success() && !octets.is_empty()).then_some(octets)
        }
        _ => {
            let _ = enfant.kill();
            let _ = enfant.wait();
            None
        }
    }
}

/// Place `octets` dans la sélection ; le contenu passe par l'entrée standard, jamais par les arguments.
pub fn offrir(mime: &str, octets: &[u8]) -> io::Result<()> {
    let mut enfant = Command::new("wl-copy")
        .args(["--type", mime])
        .stdin(Stdio::piped())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()?;
    if let Some(mut entree) = enfant.stdin.take() {
        entree.write_all(octets)?;
    }
    let statut = enfant.wait()?;
    if statut.success() {
        Ok(())
    } else {
        Err(io::Error::other(format!("wl-copy : {statut}")))
    }
}
