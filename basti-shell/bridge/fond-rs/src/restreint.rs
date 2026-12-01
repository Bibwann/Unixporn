//! Socket Wayland réservé au rendu. Le compositeur sait que ses clients sont confinés
//! (`wp_security_context_v1`) et leur cache presse-papiers, capture, saisie simulée et gestion des fenêtres.

use std::fs::{DirBuilder, Permissions};
use std::os::fd::AsFd;
use std::os::unix::fs::{DirBuilderExt, PermissionsExt};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::{Path, PathBuf};
use wayland_client::globals::{registry_queue_init, GlobalListContents};
use wayland_client::protocol::wl_registry;
use wayland_client::{delegate_noop, Connection, Dispatch, QueueHandle};
use wayland_protocols::wp::security_context::v1::client::{
    wp_security_context_manager_v1::WpSecurityContextManagerV1, wp_security_context_v1::WpSecurityContextV1,
};

struct Demande;

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Demande {
    fn event(_: &mut Self, _: &wl_registry::WlRegistry, _: wl_registry::Event, _: &GlobalListContents, _: &Connection, _: &QueueHandle<Self>) {}
}

delegate_noop!(Demande: WpSecurityContextManagerV1);
delegate_noop!(Demande: WpSecurityContextV1);

/// Le compositeur accepte des clients sur `chemin` tant que `garde` reste ouvert quelque part.
pub struct Socket {
    pub chemin: PathBuf,
    pub garde: UnixStream,
}

pub fn ouvrir(execution: &Path) -> Result<Socket, String> {
    let texte = |e: &dyn std::fmt::Display| format!("socket confiné : {e}");
    let dossier = execution.join("basti-fond");
    DirBuilder::new().recursive(true).mode(0o700).create(&dossier).map_err(|e| texte(&e))?;
    // `mode` ne vaut qu'à la création : un dossier déjà là est refermé aussi
    std::fs::set_permissions(&dossier, Permissions::from_mode(0o700)).map_err(|e| texte(&e))?;
    let chemin = dossier.join("wayland");
    let _ = std::fs::remove_file(&chemin); // reste d'une exécution précédente
    let ecoute = UnixListener::bind(&chemin).map_err(|e| texte(&e))?;
    let (garde, fin) = UnixStream::pair().map_err(|e| texte(&e))?;

    let connexion = Connection::connect_to_env().map_err(|e| texte(&e))?;
    let (globaux, mut file) = registry_queue_init::<Demande>(&connexion).map_err(|e| texte(&e))?;
    let qh = file.handle();
    let gestionnaire: WpSecurityContextManagerV1 = globaux.bind(&qh, 1..=1, ()).map_err(|e| texte(&e))?;
    let contexte = gestionnaire.create_listener(ecoute.as_fd(), fin.as_fd(), &qh, ());
    contexte.set_sandbox_engine("fr.basti.fond".into());
    contexte.set_app_id("fond-video".into());
    contexte.set_instance_id(std::process::id().to_string());
    contexte.commit();
    file.roundtrip(&mut Demande).map_err(|e| texte(&e))?;
    Ok(Socket { chemin, garde })
}
