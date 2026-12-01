//! Lecture des fonds installés par Steam. Tout ce qui vient de `project.json` est non fiable.

use serde_json::{json, Value};
use std::path::{Path, PathBuf};

pub struct Fond {
    pub id: String,
    pub titre: String,
    pub fichier: PathBuf,
    pub apercu: Option<PathBuf>,
}

const MAX_PROJET: u64 = 1024 * 1024;

pub fn racine() -> PathBuf {
    Path::new(&std::env::var("HOME").unwrap_or_default()).join(".local/share/Steam/steamapps/workshop/content/431960")
}

/// Un fichier ordinaire du dossier lui-même : ni sous-chemin, ni `..`, ni lien symbolique.
fn fichier_du_dossier(dossier: &Path, nom: &Value) -> Option<PathBuf> {
    let nom = nom.as_str()?;
    if nom.contains('/') || nom.contains("..") {
        return None;
    }
    let chemin = dossier.join(nom);
    chemin.symlink_metadata().ok()?.is_file().then_some(chemin)
}

pub fn lire(racine: &Path, id: &str) -> Option<Fond> {
    if id.is_empty() || !id.bytes().all(|o| o.is_ascii_digit()) {
        return None;
    }
    let dossier = racine.join(id);
    // un lien vers /dev/zero ou un fichier énorme remplirait la mémoire
    let description = dossier.join("project.json");
    let attributs = description.symlink_metadata().ok()?;
    if !attributs.is_file() || attributs.len() > MAX_PROJET {
        return None;
    }
    let texte = std::fs::read_to_string(description).ok()?;
    let projet: Value = serde_json::from_str(texte.trim_start_matches('\u{feff}')).ok()?;
    if !projet["type"].as_str()?.eq_ignore_ascii_case("video") {
        return None;
    }
    Some(Fond {
        id: id.into(),
        titre: projet["title"].as_str().unwrap_or(id).into(),
        fichier: fichier_du_dossier(&dossier, &projet["file"])?,
        apercu: fichier_du_dossier(&dossier, &projet["preview"]),
    })
}

pub fn json(racine: &Path) -> String {
    let mut fonds: Vec<Fond> = std::fs::read_dir(racine)
        .into_iter()
        .flatten()
        .filter_map(|e| lire(racine, e.ok()?.file_name().to_str()?))
        .collect();
    fonds.sort_by_key(|f| f.titre.to_lowercase());
    Value::Array(
        fonds
            .iter()
            .map(|f| json!({ "id": f.id, "titre": f.titre, "fichier": f.fichier, "apercu": f.apercu }))
            .collect(),
    )
    .to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn projet(id: &str, contenu: &str) -> PathBuf {
        let racine = std::env::temp_dir().join(format!("basti-fond-{}-{id}", std::process::id()));
        std::fs::create_dir_all(racine.join(id)).unwrap();
        std::fs::write(racine.join(id).join("project.json"), contenu).unwrap();
        std::fs::write(racine.join(id).join("a.mp4"), "x").unwrap();
        racine
    }

    #[test]
    fn accepte_une_video_avec_bom_et_casse_libre() {
        let r = projet("1", "\u{feff}{\"type\":\"Video\",\"file\":\"a.mp4\"}");
        assert!(lire(&r, "1").is_some());
    }

    #[test]
    fn refuse_web_type_absent_et_chemin_sortant() {
        for (id, contenu) in [
            ("2", r#"{"type":"web","file":"a.mp4"}"#),
            ("3", r#"{"file":"a.mp4"}"#),
            ("4", r#"{"type":"video","file":"../4/a.mp4"}"#),
            ("5", r#"{"type":"video","file":"/etc/passwd"}"#),
        ] {
            assert!(lire(&projet(id, contenu), id).is_none(), "{contenu}");
        }
    }

    #[test]
    fn refuse_un_projet_trop_gros_ou_en_lien() {
        let gros = format!(r#"{{"type":"video","file":"a.mp4","x":"{}"}}"#, "a".repeat(MAX_PROJET as usize));
        assert!(lire(&projet("7", &gros), "7").is_none());
        let r = projet("8", "{}");
        std::fs::remove_file(r.join("8/project.json")).unwrap();
        std::os::unix::fs::symlink("/dev/zero", r.join("8/project.json")).unwrap();
        assert!(lire(&r, "8").is_none());
    }

    #[test]
    fn refuse_un_lien_symbolique_et_un_id_non_numerique() {
        let r = projet("6", r#"{"type":"video","file":"lien.mp4"}"#);
        std::os::unix::fs::symlink("/etc/passwd", r.join("6/lien.mp4")).unwrap();
        assert!(lire(&r, "6").is_none());
        assert!(lire(&r, "../6").is_none());
    }
}
