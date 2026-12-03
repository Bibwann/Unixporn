//! Santé de la batterie et seuils de charge, lus et écrits directement dans sysfs.
//!
//! usage : battery-health [status | protect | desk | full | set <reprise> <arrêt>]

use std::env;
use std::fs;
use std::io::{self, IsTerminal};
use std::path::{Path, PathBuf};
use std::process::{Command, ExitCode};

const SEUIL_USURE_ORANGE: f64 = 80.0;
const SEUIL_USURE_ROUGE: f64 = 60.0;

const USAGE: &str = "Usage: battery-health [status | protect | desk | full | set <reprise> <arrêt>]";

struct Chemins {
    batterie: PathBuf,
    secteur: PathBuf,
    seuils_huawei: PathBuf,
}

impl Chemins {
    fn systeme() -> Self {
        Self {
            batterie: "/sys/class/power_supply/BAT0".into(),
            secteur: "/sys/class/power_supply/ADP1".into(),
            seuils_huawei: "/sys/devices/platform/huawei-wmi/charge_control_thresholds".into(),
        }
    }
}

#[derive(Debug, PartialEq)]
enum Unite {
    AmpereHeure,
    WattHeure,
}

impl Unite {
    fn symbole(&self) -> &'static str {
        match self {
            Unite::AmpereHeure => "Ah",
            Unite::WattHeure => "Wh",
        }
    }
}

struct Releve {
    statut: String,
    capacite: Option<u64>,
    pleine: Option<u64>,
    origine: Option<u64>,
    unite: Unite,
    tension_uv: Option<u64>,
    courant_ua: Option<u64>,
    puissance_uw: Option<u64>,
    cycles: Option<u64>,
    modele: String,
    fabricant: String,
    seuil_reprise: Option<u64>,
    seuil_arret: Option<u64>,
}

struct Contexte {
    secteur_branche: bool,
    service_seuils_actif: bool,
    profil_energie: Option<String>,
}

enum Commande {
    Etat,
    Seuils { reprise: u8, arret: u8 },
    Aide,
}

fn lire(dossier: &Path, nom: &str) -> Option<String> {
    let texte = fs::read_to_string(dossier.join(nom)).ok()?;
    let texte = texte.trim();
    (!texte.is_empty()).then(|| texte.to_owned())
}

fn lire_nombre(dossier: &Path, nom: &str) -> Option<u64> {
    lire(dossier, nom)?.parse().ok()
}

fn releve(batterie: &Path) -> Releve {
    // Selon le pilote, la batterie compte en charge (µAh) ou en énergie (µWh).
    let unite = if batterie.join("charge_full_design").exists() { Unite::AmpereHeure } else { Unite::WattHeure };
    let (pleine, origine) = match unite {
        Unite::AmpereHeure => ("charge_full", "charge_full_design"),
        Unite::WattHeure => ("energy_full", "energy_full_design"),
    };
    Releve {
        statut: lire(batterie, "status").unwrap_or_else(|| "Inconnu".into()),
        capacite: lire_nombre(batterie, "capacity"),
        pleine: lire_nombre(batterie, pleine),
        origine: lire_nombre(batterie, origine),
        unite,
        tension_uv: lire_nombre(batterie, "voltage_now"),
        courant_ua: lire_nombre(batterie, "current_now"),
        puissance_uw: lire_nombre(batterie, "power_now"),
        cycles: lire_nombre(batterie, "cycle_count"),
        modele: lire(batterie, "model_name").unwrap_or_else(|| "Inconnu".into()),
        fabricant: lire(batterie, "manufacturer").unwrap_or_else(|| "Inconnu".into()),
        seuil_reprise: lire_nombre(batterie, "charge_control_start_threshold"),
        seuil_arret: lire_nombre(batterie, "charge_control_end_threshold"),
    }
}

fn contexte(secteur: &Path) -> Contexte {
    let service_seuils_actif = Command::new("systemctl")
        .args(["is-active", "--quiet", "battery-charge-limit.service"])
        .status()
        .is_ok_and(|s| s.success());
    let profil_energie = Command::new("tuned-adm")
        .arg("active")
        .output()
        .ok()
        .and_then(|sortie| String::from_utf8(sortie.stdout).ok())
        .and_then(|texte| texte.split_once(": ").map(|(_, profil)| profil.trim().to_owned()));
    Contexte {
        secteur_branche: lire(secteur, "online").as_deref() == Some("1"),
        service_seuils_actif,
        profil_energie,
    }
}

fn sante_pourcent(pleine: u64, origine: u64) -> Option<f64> {
    (pleine > 0 && origine > 0).then(|| pleine as f64 / origine as f64 * 100.0)
}

/// Tension × courant quand le pilote donne les deux, sinon la puissance qu'il publie.
fn puissance_watts(tension_uv: Option<u64>, courant_ua: Option<u64>, puissance_uw: Option<u64>) -> Option<f64> {
    match (tension_uv, courant_ua, puissance_uw) {
        (Some(v), Some(i), _) if v > 0 && i > 0 => Some(v as f64 / 1e6 * (i as f64 / 1e6)),
        (_, _, Some(p)) => Some(p as f64 / 1e6),
        _ => None,
    }
}

fn lire_commande(args: &[String]) -> Result<Commande, String> {
    let mot = |i: usize| args.get(i).map(String::as_str);
    match (mot(0).unwrap_or("status"), args.len()) {
        ("status", 0 | 1) => Ok(Commande::Etat),
        ("protect", 1) => Ok(Commande::Seuils { reprise: 75, arret: 80 }),
        ("desk", 1) => Ok(Commande::Seuils { reprise: 55, arret: 60 }),
        ("full", 1) => Ok(Commande::Seuils { reprise: 95, arret: 100 }),
        ("help" | "--help" | "-h", _) => Ok(Commande::Aide),
        ("set", 3) => {
            let nombre = |i: usize| -> Result<u8, String> {
                let brut = args[i].as_str();
                brut.parse::<u8>()
                    .ok()
                    .filter(|n| *n <= 100)
                    .ok_or_else(|| format!("« {brut} » n'est pas un pourcentage entre 0 et 100."))
            };
            let (reprise, arret) = (nombre(1)?, nombre(2)?);
            if reprise >= arret {
                return Err(format!("La reprise ({reprise} %) doit être sous l'arrêt ({arret} %)."));
            }
            Ok(Commande::Seuils { reprise, arret })
        }
        ("set", _) => Err("Usage : battery-health set <reprise> <arrêt>".into()),
        (autre, _) => Err(format!("Option inconnue : {autre}\n{USAGE}")),
    }
}

fn peindre(couleur: bool, code: &str, texte: &str) -> String {
    if couleur { format!("\x1b[{code}m{texte}\x1b[0m") } else { texte.to_owned() }
}

fn valeur_ou_nd(valeur: Option<u64>, suffixe: &str) -> String {
    valeur.map_or_else(|| "N/A".into(), |v| format!("{v}{suffixe}"))
}

fn rapport(r: &Releve, ctx: &Contexte, couleur: bool) -> String {
    let p = |code: &str, texte: &str| peindre(couleur, code, texte);
    let (gras, vert, jaune, rouge, cyan, gris) = ("1", "32", "33", "31", "36", "90");
    let trait_ = p("1;34", &"=".repeat(54));
    let mut s = String::new();
    let mut ligne = |texte: String| {
        s.push_str(&texte);
        s.push('\n');
    };

    ligne(trait_.clone());
    ligne(p("1;36", "   DIAGNOSTIC & PROTECTIONS DE LA BATTERIE LINUX"));
    ligne(trait_.clone());
    let secteur = if ctx.secteur_branche { p(vert, "OUI") } else { p(jaune, "NON (sur batterie)") };
    ligne(p(gris, &format!("Matériel : {} {} | Secteur branché : ", r.fabricant, r.modele)) + &secteur);
    ligne(String::new());

    ligne(p(gras, "1. ÉTAT DE SANTÉ & DÉGRADATION :"));
    match r.pleine.zip(r.origine).and_then(|(pleine, origine)| sante_pourcent(pleine, origine)) {
        Some(sante) => {
            let code = if sante < SEUIL_USURE_ROUGE { rouge } else if sante < SEUIL_USURE_ORANGE { jaune } else { vert };
            ligne(format!(
                "   • Santé globale : {} (Usure : {:.1} %)",
                p(&format!("1;{code}"), &format!("{sante:.1} %")),
                100.0 - sante
            ));
        }
        None => ligne("   • Santé globale : N/A".into()),
    }
    ligne(format!("   • Cycles de charge : {}", p(gras, &valeur_ou_nd(r.cycles, ""))));
    ligne(format!("   • Capacité actuelle : {} ({})", p(gras, &valeur_ou_nd(r.capacite, " %")), r.statut));
    if let (Some(pleine), Some(origine)) = (r.pleine, r.origine) {
        let u = r.unite.symbole();
        ligne(format!(
            "   • Capacité résiduelle : {:.2} {u} / Origine : {:.2} {u}",
            pleine as f64 / 1e6,
            origine as f64 / 1e6
        ));
    }
    let tension = r.tension_uv.map_or_else(|| "N/A".into(), |v| format!("{:.2} V", v as f64 / 1e6));
    let puissance = puissance_watts(r.tension_uv, r.courant_ua, r.puissance_uw)
        .map_or_else(|| "N/A".into(), |w| format!("{w:.2} W"));
    ligne(format!("   • Tension / Puissance : {tension} | {puissance}"));
    ligne(String::new());

    ligne(p(gras, "2. PROTECTIONS ACTIVES CONTRE L'USURE :"));
    match r.seuil_arret {
        Some(arret) if arret < 100 => {
            ligne(format!("   • Seuil d'arrêt de charge : {}", p("1;32", &format!("{arret} % (PROTECTION ACTIVE)"))));
            ligne(format!("   • Seuil de reprise de charge : {}", p(cyan, &valeur_ou_nd(r.seuil_reprise, " %"))));
            ligne(p(gris, &format!("   • Note : la batterie ne se recharge pas au-delà de {arret} % pour préserver la chimie Li-ion.")));
        }
        _ => ligne(format!("   • Seuil d'arrêt de charge : {}", p(jaune, "100 % ou inconnu (aucune limitation active)"))),
    }
    let service = if ctx.service_seuils_actif { p(vert, "Actif (au démarrage)") } else { p(jaune, "Non configuré") };
    ligne(format!("   • Service de persistance : {service}"));
    ligne(format!("   • Profil énergétique système : {}", p(cyan, ctx.profil_energie.as_deref().unwrap_or("N/A"))));
    ligne(String::new());

    ligne(p(gras, "3. GESTION DES MODES :"));
    ligne(format!("   {} : limite 75-80 % (recommandé au quotidien)", p(gras, "battery-health protect")));
    ligne(format!("   {} : limite 55-60 % (si branché en permanence)", p(gras, "battery-health desk   ")));
    ligne(format!("   {} : charge à 100 % (avant un déplacement)", p(gras, "battery-health full   ")));
    ligne(trait_);
    s
}

enum Ecriture {
    Faite,
    Refusee,
}

/// Écrit un fichier sysfs qui doit déjà exister ; un refus de droits n'est pas une erreur ici.
fn ecrire_sysfs(chemin: &Path, contenu: &str) -> Result<Ecriture, String> {
    if !chemin.exists() {
        return Ok(Ecriture::Refusee);
    }
    match fs::write(chemin, contenu) {
        Ok(()) => Ok(Ecriture::Faite),
        Err(e) if e.kind() == io::ErrorKind::PermissionDenied => Ok(Ecriture::Refusee),
        Err(e) => Err(format!("Écriture dans {} impossible : {e}", chemin.display())),
    }
}

fn appliquer_seuils(chemins: &Chemins, reprise: u8, arret: u8) -> Result<(), String> {
    if let Ecriture::Faite = ecrire_sysfs(&chemins.seuils_huawei, &format!("{reprise} {arret}"))? {
        return Ok(());
    }
    let fin = chemins.batterie.join("charge_control_end_threshold");
    // Le seuil de reprise n'existe pas sur tous les pilotes : son refus n'empêche pas le seuil d'arrêt.
    let _ = ecrire_sysfs(&chemins.batterie.join("charge_control_start_threshold"), &reprise.to_string());
    if let Ecriture::Faite = ecrire_sysfs(&fin, &arret.to_string())? {
        return Ok(());
    }
    let cible = if chemins.seuils_huawei.exists() { &chemins.seuils_huawei } else { &fin };
    Err(format!(
        "Droits root requis pour écrire les seuils. Lance :\nsudo sh -c 'echo \"{reprise} {arret}\" > {}'",
        cible.display()
    ))
}

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let commande = match lire_commande(&args) {
        Ok(c) => c,
        Err(message) => {
            eprintln!("{message}");
            return ExitCode::FAILURE;
        }
    };
    let chemins = Chemins::systeme();
    match commande {
        Commande::Aide => println!("{USAGE}"),
        Commande::Etat => {
            if !chemins.batterie.is_dir() {
                eprintln!("Aucune batterie détectée dans {}.", chemins.batterie.display());
                return ExitCode::FAILURE;
            }
            let couleur = io::stdout().is_terminal() && env::var_os("NO_COLOR").is_none();
            print!("{}", rapport(&releve(&chemins.batterie), &contexte(&chemins.secteur), couleur));
        }
        Commande::Seuils { reprise, arret } => match appliquer_seuils(&chemins, reprise, arret) {
            Ok(()) => println!("Seuils appliqués : reprise {reprise} %, arrêt {arret} %."),
            Err(message) => {
                eprintln!("{message}");
                return ExitCode::FAILURE;
            }
        },
    }
    ExitCode::SUCCESS
}

#[cfg(test)]
mod tests {
    use super::*;

    fn dossier_vide(nom: &str) -> PathBuf {
        let d = env::temp_dir().join(format!("battery-health-{nom}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d
    }

    fn mots(args: &[&str]) -> Vec<String> {
        args.iter().map(|s| s.to_string()).collect()
    }

    #[test]
    fn sante_est_le_rapport_pleine_sur_origine() {
        let sante = sante_pourcent(5_446_000, 5_885_000).unwrap();
        assert!((sante - 92.54).abs() < 0.01);
    }

    #[test]
    fn sante_inconnue_si_capacite_d_origine_nulle() {
        assert_eq!(sante_pourcent(5_000_000, 0), None);
    }

    #[test]
    fn puissance_vient_de_tension_fois_courant() {
        let w = puissance_watts(Some(14_946_000), Some(868_000), None).unwrap();
        assert!((w - 12.97).abs() < 0.01);
    }

    #[test]
    fn puissance_publiee_sert_quand_le_courant_manque() {
        // Le script bash prenait power_now pour un courant et affichait des watts faux.
        let w = puissance_watts(Some(15_000_000), None, Some(9_000_000)).unwrap();
        assert!((w - 9.0).abs() < f64::EPSILON);
    }

    #[test]
    fn releve_en_energie_donne_des_wattheures() {
        let d = dossier_vide("energie");
        fs::write(d.join("energy_full"), "40000000\n").unwrap();
        fs::write(d.join("energy_full_design"), "50000000\n").unwrap();
        let r = releve(&d);
        assert_eq!(r.unite, Unite::WattHeure);
        assert_eq!(r.pleine, Some(40_000_000));
    }

    #[test]
    fn releve_ignore_un_fichier_illisible_sans_planter() {
        let d = dossier_vide("illisible");
        fs::write(d.join("capacity"), "pas un nombre").unwrap();
        assert_eq!(releve(&d).capacite, None);
    }

    #[test]
    fn set_refuse_une_reprise_au_dessus_de_l_arret() {
        assert!(lire_commande(&mots(&["set", "80", "70"])).is_err());
    }

    #[test]
    fn set_refuse_un_pourcentage_hors_bornes_ou_non_numerique() {
        assert!(lire_commande(&mots(&["set", "50", "101"])).is_err());
        assert!(lire_commande(&mots(&["set", "abc", "80"])).is_err());
    }

    #[test]
    fn modes_nommes_gardent_les_seuils_historiques() {
        let seuils = |mot: &str| match lire_commande(&mots(&[mot])).unwrap() {
            Commande::Seuils { reprise, arret } => (reprise, arret),
            _ => panic!("pas une commande de seuils"),
        };
        assert_eq!(seuils("protect"), (75, 80));
        assert_eq!(seuils("desk"), (55, 60));
        assert_eq!(seuils("full"), (95, 100));
    }

    #[test]
    fn commande_inconnue_est_refusee() {
        assert!(lire_commande(&mots(&["nimporte"])).is_err());
    }

    #[test]
    fn seuils_ecrits_dans_la_batterie_si_huawei_absent() {
        let d = dossier_vide("ecriture");
        fs::write(d.join("charge_control_start_threshold"), "0").unwrap();
        fs::write(d.join("charge_control_end_threshold"), "100").unwrap();
        let chemins = Chemins { batterie: d.clone(), secteur: d.join("secteur"), seuils_huawei: d.join("absent") };
        appliquer_seuils(&chemins, 75, 80).unwrap();
        assert_eq!(fs::read_to_string(d.join("charge_control_start_threshold")).unwrap(), "75");
        assert_eq!(fs::read_to_string(d.join("charge_control_end_threshold")).unwrap(), "80");
    }

    #[test]
    fn seuils_ecrits_dans_le_fichier_huawei_quand_il_existe() {
        let d = dossier_vide("huawei");
        fs::write(d.join("seuils"), "0 100").unwrap();
        let chemins = Chemins { batterie: d.join("bat"), secteur: d.join("secteur"), seuils_huawei: d.join("seuils") };
        appliquer_seuils(&chemins, 55, 60).unwrap();
        assert_eq!(fs::read_to_string(d.join("seuils")).unwrap(), "55 60");
    }

    #[test]
    fn echec_sans_fichier_de_seuils_dit_quoi_faire() {
        let d = dossier_vide("aucun");
        let chemins = Chemins { batterie: d.join("bat"), secteur: d.join("secteur"), seuils_huawei: d.join("absent") };
        let message = appliquer_seuils(&chemins, 75, 80).unwrap_err();
        assert!(message.contains("sudo"));
    }

    #[test]
    fn rapport_annonce_la_protection_sous_cent_pour_cent() {
        let d = dossier_vide("rapport");
        fs::write(d.join("charge_full"), "5000000").unwrap();
        fs::write(d.join("charge_full_design"), "5000000").unwrap();
        fs::write(d.join("charge_control_end_threshold"), "90").unwrap();
        let ctx = Contexte { secteur_branche: true, service_seuils_actif: false, profil_energie: None };
        let texte = rapport(&releve(&d), &ctx, false);
        assert!(texte.contains("90 % (PROTECTION ACTIVE)"));
        assert!(texte.contains("100.0 %"));
    }

    #[test]
    fn rapport_sans_couleur_ne_contient_aucun_code_ansi() {
        let d = dossier_vide("monochrome");
        let ctx = Contexte { secteur_branche: false, service_seuils_actif: true, profil_energie: Some("balanced".into()) };
        assert!(!rapport(&releve(&d), &ctx, false).contains('\x1b'));
    }
}
