//! Fréquence de l'écran selon l'alimentation : basse en profil Économie, ou sur batterie hors profil
//! Performance ; haute sinon. Le programme dort tant qu'UPower et le gestionnaire de profils se taisent.
//!
//! usage : basti-hz <sortie> <mode haut> <mode bas>      (modes tels que les nomme kscreen-doctor)

use std::process::{Command, ExitCode};
use std::sync::mpsc::{channel, RecvTimeoutError, Sender};
use std::thread;
use std::time::Duration;
use zbus::blocking::fdo::PropertiesProxy;
use zbus::blocking::Connection;
use zbus::names::InterfaceName;
use zbus::zvariant::OwnedValue;

/// Un objet D-Bus système dont on lit une propriété ; son nom de service sert aussi de nom d'interface.
struct Source {
    proprietes: PropertiesProxy<'static>,
    interface: InterfaceName<'static>,
}

impl Source {
    fn ouvrir(bus: &Connection, service: &'static str, chemin: &'static str) -> zbus::Result<Self> {
        Ok(Self {
            proprietes: PropertiesProxy::builder(bus).destination(service)?.path(chemin)?.build()?,
            interface: InterfaceName::try_from(service)?,
        })
    }

    fn lire<T: TryFrom<OwnedValue>>(&self, nom: &str) -> Option<T> {
        self.proprietes.get(self.interface.clone(), nom).ok()?.try_into().ok()
    }

    /// Signale chaque changement de propriété ; l'abonnement est posé avant le retour.
    fn suivre(&self, reveil: Sender<()>) -> zbus::Result<()> {
        let changements = self.proprietes.receive_properties_changed()?;
        thread::spawn(move || {
            for _ in changements {
                if reveil.send(()).is_err() {
                    return;
                }
            }
            // bus perdu : sortir pour que systemd relance
            std::process::exit(1);
        });
        Ok(())
    }
}

const PREMIER_ESSAI: Duration = Duration::from_secs(2);
const DERNIER_ESSAI: Duration = Duration::from_secs(300);

fn profils(bus: &Connection) -> zbus::Result<Source> {
    let actuel = Source::ouvrir(bus, "org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles")?;
    if actuel.lire::<String>("ActiveProfile").is_some() {
        return Ok(actuel);
    }
    Source::ouvrir(bus, "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles")
}

fn frequence_basse(profil: &str, sur_batterie: bool) -> bool {
    profil == "power-saver" || (sur_batterie && profil != "performance")
}

fn servir(sortie: &str, haut: &str, bas: &str) -> zbus::Result<()> {
    let bus = Connection::system()?;
    let alimentation = Source::ouvrir(&bus, "org.freedesktop.UPower", "/org/freedesktop/UPower")?;
    let profils = profils(&bus)?;
    let (reveil, attente) = channel();
    alimentation.suivre(reveil.clone())?;
    profils.suivre(reveil.clone())?;

    let mut applique = None;
    let mut delai = PREMIER_ESSAI;
    loop {
        let sur_batterie = alimentation.lire("OnBattery").unwrap_or(false);
        let profil: String = profils.lire("ActiveProfile").unwrap_or_else(|| "balanced".into());
        let mode = if frequence_basse(&profil, sur_batterie) { bas } else { haut };
        if applique != Some(mode) {
            match Command::new("kscreen-doctor").arg(format!("output.{sortie}.mode.{mode}")).output() {
                Ok(r) if r.status.success() => {
                    applique = Some(mode);
                    println!("{sortie} -> {mode} (profil={profil}, sur batterie={sur_batterie})");
                }
                Ok(r) => eprintln!("kscreen-doctor a refusé {mode} : {}", r.status),
                Err(e) => eprintln!("kscreen-doctor introuvable : {e}"),
            }
        }
        // mode pas encore appliqué (écran pas prêt à l'ouverture de session) : nouvel essai, de plus en plus espacé
        if applique == Some(mode) {
            delai = PREMIER_ESSAI;
            if attente.recv().is_err() {
                return Ok(());
            }
        } else {
            match attente.recv_timeout(delai) {
                Err(RecvTimeoutError::Disconnected) => return Ok(()),
                Err(RecvTimeoutError::Timeout) => delai = (delai * 2).min(DERNIER_ESSAI),
                Ok(()) => {}
            }
        }
        // plusieurs propriétés changent à la fois : un seul passage les couvre
        while attente.try_recv().is_ok() {}
    }
}

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let [sortie, haut, bas] = args.as_slice() else {
        eprintln!("usage : basti-hz <sortie> <mode haut> <mode bas>");
        return ExitCode::from(2);
    };
    match servir(sortie, haut, bas) {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("basti-hz : {e}");
            ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod tests {
    use super::frequence_basse;

    #[test]
    fn economie_toujours_basse_performance_toujours_haute() {
        for batterie in [false, true] {
            assert!(frequence_basse("power-saver", batterie));
            assert!(!frequence_basse("performance", batterie));
        }
    }

    #[test]
    fn equilibre_baisse_seulement_sur_batterie() {
        assert!(frequence_basse("balanced", true));
        assert!(!frequence_basse("balanced", false));
    }
}
