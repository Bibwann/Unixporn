//! Historique du presse-papiers de basti-shell (remplace Klipper quand plasmashell est arrêté).
//! `wl-paste --watch` rappelle ce programme à chaque changement : rien ne tourne entre deux copies.
//!
//! usage : basti-presse daemon|capture|purger <heures> | copier|supprimer <id> | vider
//! `<heures>` : durée de vie d'une entrée, 0 pour la garder sans limite.

mod historique;
mod selection;

use historique::{apercu_texte, identifiant, sans_expirees, Contenu, Entree, Historique};
use std::io;
use std::os::unix::process::CommandExt;
use std::path::PathBuf;
use std::process::{Command, ExitCode};
use std::thread;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const MAX_TEXTE: usize = 64 * 1024;
const MAX_IMAGE: usize = 8 * 1024 * 1024;
const TEXTE_UTF8: &str = "text/plain;charset=utf-8";
/// Délai laissé à une appli qui vide la sélection juste avant d'y poser sa nouvelle copie.
const ATTENTE_VIDAGE: Duration = Duration::from_millis(400);

fn main() -> ExitCode {
    match executer(&std::env::args().skip(1).collect::<Vec<_>>()) {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("basti-presse : {e}");
            ExitCode::FAILURE
        }
    }
}

fn executer(args: &[String]) -> io::Result<()> {
    let historique = Historique::ouvrir(dossier_etat()?)?;
    match args.iter().map(String::as_str).collect::<Vec<_>>()[..] {
        ["daemon", heures] => surveiller(&historique, duree(heures)?),
        ["capture", heures] => capturer(&historique, duree(heures)?),
        ["purger", heures] => {
            let heures = duree(heures)?;
            modifier(&historique, |entrees| sans_expirees(entrees, heures, maintenant()))
        }
        ["copier", id] => match historique.charger().iter().find(|e| e.id == id) {
            Some(entree) => reoffrir(&historique, entree),
            None => Ok(()),
        },
        ["supprimer", id] => modifier(&historique, |entrees| entrees.retain(|e| e.id != id)),
        ["vider"] => modifier(&historique, Vec::clear),
        _ => Err(invalide("usage : basti-presse daemon|capture|purger <heures> | copier|supprimer <id> | vider")),
    }
}

fn invalide(message: &str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidInput, message)
}

fn duree(texte: &str) -> io::Result<u64> {
    texte.parse().map_err(|_| invalide("durée en heures attendue"))
}

fn dossier_etat() -> io::Result<PathBuf> {
    let base = match std::env::var_os("XDG_STATE_HOME").filter(|v| !v.is_empty()) {
        Some(dossier) => PathBuf::from(dossier),
        None => PathBuf::from(std::env::var_os("HOME").ok_or_else(|| invalide("HOME absente"))?).join(".local/state"),
    };
    Ok(base.join("basti-shell"))
}

fn maintenant() -> u64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_millis() as u64)
}

/// N'écrit que si `changement` retire quelque chose.
fn modifier(historique: &Historique, changement: impl FnOnce(&mut Vec<Entree>)) -> io::Result<()> {
    let _verrou = historique.verrouiller()?;
    let mut entrees = historique.charger();
    let avant = entrees.len();
    changement(&mut entrees);
    if entrees.len() != avant {
        historique.sauvegarder(&entrees)?;
    }
    Ok(())
}

/// Devient `wl-paste --watch`, qui rappellera `capture`.
fn surveiller(historique: &Historique, heures: u64) -> io::Result<()> {
    historique.restreindre()?;
    modifier(historique, |entrees| sans_expirees(entrees, heures, maintenant()))?;
    let moi = std::env::current_exe()?;
    // `exec` ne revient qu'en cas d'échec
    Err(Command::new("wl-paste").arg("--watch").arg(moi).arg("capture").arg(heures.to_string()).exec())
}

fn capturer(historique: &Historique, heures: u64) -> io::Result<()> {
    selection::ecouler_entree();
    let _verrou = historique.verrouiller()?;
    // fourni par `wl-paste --watch` : data, nil (vide), clear (vidage voulu) ou sensitive
    let etat = std::env::var("CLIPBOARD_STATE").unwrap_or_else(|_| "data".into());

    // La fenêtre source s'est fermée : on ne ré-offre que si c'est bien sa copie qui est enregistrée,
    // sinon un mot de passe ou un contenu non géré serait remplacé par une ancienne copie.
    if etat == "nil" {
        thread::sleep(ATTENTE_VIDAGE);
        if !selection::types().is_empty() {
            return Ok(());
        }
        let mut entrees = historique.charger();
        sans_expirees(&mut entrees, heures, maintenant());
        return match entrees.first() {
            Some(entree) if entree.id == historique.courante() => reoffrir(historique, entree),
            _ => Ok(()),
        };
    }

    let types = selection::types();
    if etat == "data" && types.is_empty() {
        return Ok(()); // lecture en échec : ne rien conclure
    }
    let nouvelle = if etat == "data" && !secret(&types) { lire_selection(historique, &types)? } else { None };
    historique.noter_courante(nouvelle.as_ref().map_or("", |e| e.id.as_str()))?;

    let mut entrees = historique.charger();
    let avant = entrees.len();
    sans_expirees(&mut entrees, heures, maintenant());
    match nouvelle {
        Some(entree) => {
            entrees.retain(|e| e.id != entree.id);
            entrees.insert(0, entree);
        }
        None if entrees.len() == avant => return Ok(()),
        None => {}
    }
    historique.sauvegarder(&entrees)
}

/// Marque posée par les gestionnaires de mots de passe : ce contenu ne doit jamais être enregistré.
fn secret(types: &[String]) -> bool {
    types.iter().any(|t| t.contains("passwordManagerHint") || t.contains("x-kde-password"))
}

/// Type de texte à demander ; le texte passe avant l'image, un tableur offre les deux.
fn type_texte(types: &[String]) -> Option<&'static str> {
    let offre = |t: &str| types.iter().any(|o| o == t);
    if offre(TEXTE_UTF8) {
        Some(TEXTE_UTF8)
    } else if types.iter().any(|t| t.starts_with("text/plain")) || offre("UTF8_STRING") {
        Some("text/plain")
    } else {
        None
    }
}

fn lire_selection(historique: &Historique, types: &[String]) -> io::Result<Option<Entree>> {
    if let Some(octets) = type_texte(types).and_then(|mime| selection::lire(mime, MAX_TEXTE)) {
        let texte = String::from_utf8_lossy(&octets).into_owned();
        if !texte.trim().is_empty() {
            return Ok(Some(Entree {
                id: identifiant(texte.as_bytes()),
                apercu: apercu_texte(&texte),
                contenu: Contenu::Texte { texte },
                ts: maintenant(),
            }));
        }
    }
    if !types.iter().any(|t| t == "image/png") {
        return Ok(None);
    }
    let Some(octets) = selection::lire("image/png", MAX_IMAGE) else { return Ok(None) };
    let id = identifiant(&octets);
    let Some(chemin) = historique.image(&id) else { return Ok(None) };
    historique.ecrire(&chemin, &octets)?;
    Ok(Some(Entree {
        apercu: format!("Image PNG ({} Ko)", (octets.len() / 1024).max(1)),
        contenu: Contenu::Image { chemin },
        id,
        ts: maintenant(),
    }))
}

fn reoffrir(historique: &Historique, entree: &Entree) -> io::Result<()> {
    match &entree.contenu {
        Contenu::Texte { texte } => selection::offrir(TEXTE_UTF8, texte.as_bytes()),
        Contenu::Image { .. } => {
            let chemin = historique.image(&entree.id).ok_or_else(|| invalide("identifiant d'image invalide"))?;
            selection::offrir("image/png", &std::fs::read(chemin)?)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn types(liste: &[&str]) -> Vec<String> {
        liste.iter().map(|t| t.to_string()).collect()
    }

    #[test]
    fn un_mot_de_passe_est_reconnu() {
        assert!(secret(&types(&["text/plain", "x-kde-passwordManagerHint"])));
        assert!(!secret(&types(&["text/plain", "image/png"])));
    }

    #[test]
    fn prefere_le_texte_utf8_et_laisse_les_images() {
        assert_eq!(type_texte(&types(&["text/plain", TEXTE_UTF8])), Some(TEXTE_UTF8));
        assert_eq!(type_texte(&types(&["UTF8_STRING"])), Some("text/plain"));
        assert_eq!(type_texte(&types(&["image/png", "text/html"])), None);
    }
}
