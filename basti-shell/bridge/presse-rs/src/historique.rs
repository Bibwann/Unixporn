//! Historique sur disque, lu aussi par `services/PressePapiers.qml`. Il contient tout ce qui est copié :
//! chaque fichier naît lisible par son seul propriétaire.

use serde::{Deserialize, Serialize};
use serde_json::Value;
use sha1::{Digest, Sha1};
use std::fs::{self, DirBuilder, File, OpenOptions, Permissions};
use std::io::{self, Write};
use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt, PermissionsExt};
use std::path::{Path, PathBuf};

pub const MAX_ENTREES: usize = 40;
const APERCU_MAX: usize = 180; // en caractères

#[derive(Serialize, Deserialize, Clone, PartialEq, Debug)]
#[serde(tag = "type", rename_all = "lowercase")]
pub enum Contenu {
    Texte { texte: String },
    Image { chemin: PathBuf },
}

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Entree {
    pub id: String,
    #[serde(flatten)]
    pub contenu: Contenu,
    pub apercu: String,
    /// millisecondes depuis l'époque Unix
    pub ts: u64,
}

/// Seize chiffres hexadécimaux du SHA-1 : une même copie garde le même identifiant.
pub fn identifiant(octets: &[u8]) -> String {
    Sha1::digest(octets)[..8].iter().map(|o| format!("{o:02x}")).collect()
}

pub fn apercu_texte(texte: &str) -> String {
    let lignes: Vec<&str> = texte.trim().lines().take(3).collect();
    lignes.join(" ").chars().take(APERCU_MAX).collect()
}

/// Retire les entrées plus vieilles que `heures` ; 0 les garde toutes.
pub fn sans_expirees(entrees: &mut Vec<Entree>, heures: u64, maintenant: u64) {
    if heures > 0 {
        let limite = maintenant.saturating_sub(heures.saturating_mul(3_600_000));
        entrees.retain(|e| e.ts >= limite);
    }
}

pub struct Historique {
    dossier: PathBuf,
}

impl Historique {
    pub fn ouvrir(dossier: PathBuf) -> io::Result<Self> {
        let historique = Self { dossier };
        DirBuilder::new().recursive(true).mode(0o700).create(historique.images())?;
        Ok(historique)
    }

    fn fichier(&self) -> PathBuf {
        self.dossier.join("presse-papiers.json")
    }

    fn images(&self) -> PathBuf {
        self.dossier.join("presse-papiers-imgs")
    }

    /// Le chemin d'une image vient de son identifiant, jamais du fichier d'historique.
    pub fn image(&self, id: &str) -> Option<PathBuf> {
        let valide = !id.is_empty() && id.bytes().all(|o| o.is_ascii_hexdigit());
        valide.then(|| self.images().join(format!("{id}.png")))
    }

    /// Verrou tenu jusqu'à la fermeture du fichier rendu : une seule instance modifie à la fois.
    pub fn verrouiller(&self) -> io::Result<File> {
        let verrou = prive().create(true).truncate(false).open(self.dossier.join(".presse-papiers.verrou"))?;
        verrou.lock()?;
        Ok(verrou)
    }

    /// Referme les permissions de ce qu'une version précédente aurait laissé plus ouvert.
    pub fn restreindre(&self) -> io::Result<()> {
        fs::set_permissions(self.images(), Permissions::from_mode(0o700))?;
        let images = fs::read_dir(self.images())?.filter_map(|e| Some(e.ok()?.path()));
        for chemin in images.chain([self.fichier()]).filter(|c| c.is_file()) {
            fs::set_permissions(chemin, Permissions::from_mode(0o600))?;
        }
        Ok(())
    }

    /// Un fichier illisible donne un historique vide ; une entrée abîmée est seule ignorée.
    pub fn charger(&self) -> Vec<Entree> {
        let Ok(texte) = fs::read_to_string(self.fichier()) else { return Vec::new() };
        let Ok(valeurs) = serde_json::from_str::<Vec<Value>>(&texte) else {
            eprintln!("basti-presse : historique illisible, repris à vide");
            return Vec::new();
        };
        valeurs.into_iter().filter_map(|v| serde_json::from_value(v).ok()).collect()
    }

    /// Écrit au plus `MAX_ENTREES` entrées et efface les images que plus aucune ne désigne.
    pub fn sauvegarder(&self, entrees: &[Entree]) -> io::Result<()> {
        let entrees = &entrees[..entrees.len().min(MAX_ENTREES)];
        self.ecrire(&self.fichier(), &serde_json::to_vec(entrees)?)?;
        let gardees: Vec<PathBuf> = entrees
            .iter()
            .filter(|e| matches!(e.contenu, Contenu::Image { .. }))
            .filter_map(|e| self.image(&e.id))
            .collect();
        for image in fs::read_dir(self.images())? {
            let chemin = image?.path();
            if !gardees.contains(&chemin) {
                fs::remove_file(chemin)?;
            }
        }
        Ok(())
    }

    /// Remplacement atomique : un lecteur voit l'ancien contenu ou le nouveau, jamais un morceau.
    pub fn ecrire(&self, cible: &Path, octets: &[u8]) -> io::Result<()> {
        let provisoire = self.dossier.join(format!(".presse-papiers.{}.tmp", std::process::id()));
        let _ = fs::remove_file(&provisoire); // reste d'une instance interrompue
        prive().create_new(true).open(&provisoire)?.write_all(octets)?;
        fs::rename(&provisoire, cible)
    }

    /// Identifiant de la sélection en cours, vide si elle n'est pas dans l'historique.
    pub fn courante(&self) -> String {
        fs::read_to_string(self.dossier.join(".presse-papiers.derniere")).unwrap_or_default()
    }

    pub fn noter_courante(&self, id: &str) -> io::Result<()> {
        self.ecrire(&self.dossier.join(".presse-papiers.derniere"), id.as_bytes())
    }
}

fn prive() -> OpenOptions {
    let mut options = OpenOptions::new();
    options.write(true).mode(0o600);
    options
}

#[cfg(test)]
mod tests {
    use super::*;

    fn temporaire(nom: &str) -> Historique {
        let dossier = std::env::temp_dir().join(format!("basti-presse-{}-{nom}", std::process::id()));
        let _ = fs::remove_dir_all(&dossier);
        Historique::ouvrir(dossier).unwrap()
    }

    fn texte(id: &str, ts: u64) -> Entree {
        Entree { id: id.into(), contenu: Contenu::Texte { texte: id.into() }, apercu: id.into(), ts }
    }

    fn mode(chemin: &Path) -> u32 {
        fs::metadata(chemin).unwrap().permissions().mode() & 0o777
    }

    #[test]
    fn identifiant_stable_avec_l_historique_existant() {
        assert_eq!(identifiant(b"abc"), "a9993e364706816a");
    }

    #[test]
    fn apercu_coupe_entre_deux_caracteres() {
        let long = "é🎉".repeat(200);
        assert_eq!(apercu_texte(&long).chars().count(), APERCU_MAX);
        assert_eq!(apercu_texte("  un\ndeux\ntrois\nquatre "), "un deux trois");
    }

    #[test]
    fn expiration_selon_la_duree_et_zero_garde_tout() {
        let heure = 3_600_000;
        let mut entrees = vec![texte("a", 100 * heure), texte("b", 70 * heure)];
        sans_expirees(&mut entrees, 0, 100 * heure);
        assert_eq!(entrees.len(), 2);
        sans_expirees(&mut entrees, 24, 100 * heure);
        assert_eq!(entrees.len(), 1);
        assert_eq!(entrees[0].id, "a");
    }

    #[test]
    fn relit_le_format_ecrit_et_ignore_une_entree_abimee() {
        let h = temporaire("format");
        let json = r#"[{"id":"a1","type":"texte","texte":"x","apercu":"x","ts":5},{"id":"cassee"},
            {"id":"b2","type":"image","chemin":"/x/b2.png","apercu":"Image","ts":6}]"#;
        fs::write(h.fichier(), json).unwrap();
        let entrees = h.charger();
        assert_eq!(entrees.len(), 2);
        h.sauvegarder(&entrees).unwrap();
        let relu: Value = serde_json::from_slice(&fs::read(h.fichier()).unwrap()).unwrap();
        assert_eq!(relu[0]["type"], "texte");
        assert_eq!(relu[1]["chemin"], "/x/b2.png");
        assert_eq!(mode(&h.fichier()), 0o600);
        assert_eq!(mode(&h.images()), 0o700);
    }

    #[test]
    fn limite_les_entrees_et_efface_les_images_orphelines() {
        let h = temporaire("limite");
        let gardee = h.image("aa").unwrap();
        let orpheline = h.image("bb").unwrap();
        fs::write(&gardee, "x").unwrap();
        fs::write(&orpheline, "x").unwrap();
        let mut entrees =
            vec![Entree { id: "aa".into(), contenu: Contenu::Image { chemin: gardee.clone() }, apercu: String::new(), ts: 1 }];
        entrees.extend((0..60).map(|i| texte(&format!("{i}"), 1)));
        h.sauvegarder(&entrees).unwrap();
        assert_eq!(h.charger().len(), MAX_ENTREES);
        assert!(gardee.exists() && !orpheline.exists());
    }

    #[test]
    fn refuse_un_identifiant_qui_sortirait_du_dossier() {
        let h = temporaire("chemin");
        for id in ["../x", "a/b", "", ".."] {
            assert!(h.image(id).is_none(), "{id}");
        }
    }
}
