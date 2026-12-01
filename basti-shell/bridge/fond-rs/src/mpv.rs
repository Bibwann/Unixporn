//! Le peu de l'API C de libmpv nécessaire au rendu (en-têtes `client.h`, `render.h`, `render_gl.h`).

use libloading::Library;
use std::ffi::{c_char, c_int, c_void, CStr, CString};
use std::ptr::null_mut;

type Rappel = extern "C" fn(*mut c_void);

#[repr(C)]
struct Parametre {
    genre: c_int,
    donnee: *mut c_void,
}

#[repr(C)]
struct InitGl {
    adresse: extern "C" fn(*mut c_void, *const c_char) -> *mut c_void,
    contexte: *mut c_void,
}

#[repr(C)]
struct Cible {
    fbo: c_int,
    largeur: c_int,
    hauteur: c_int,
    format: c_int,
}

#[repr(C)]
struct Evenement {
    genre: c_int,
    erreur: c_int,
    reponse: u64,
    donnee: *const FinDeFichier,
}

#[repr(C)]
struct FinDeFichier {
    raison: c_int,
}

const TYPE_API: c_int = 1;
const INIT_OPENGL: c_int = 2;
const FBO_OPENGL: c_int = 3;
const RETOURNER: c_int = 4;
const AFFICHAGE_WAYLAND: c_int = 9;
const IMAGE_PRETE: u64 = 1;
const EVENEMENT_AUCUN: c_int = 0;
const EVENEMENT_ARRET: c_int = 1;
const EVENEMENT_FIN_FICHIER: c_int = 7;
const FIN_EN_ERREUR: c_int = 4;

pub struct Lecteur {
    lib: Library,
    mpv: *mut c_void,
    rendu: *mut c_void,
}

macro_rules! appel {
    ($lib:expr, $nom:ident, fn($($t:ty),*) $(-> $r:ty)?) => {
        *$lib.get::<unsafe extern "C" fn($($t),*) $(-> $r)?>(concat!(stringify!($nom), "\0").as_bytes())
            .map_err(|e| e.to_string())?
    };
}

impl Lecteur {
    /// `adresse` donne les fonctions OpenGL du contexte courant ; `affichage` est le `wl_display`.
    /// `reveil` est appelé depuis les fils de mpv : il ne doit que réveiller la boucle.
    pub fn ouvrir(
        fichier: &str,
        adresse: extern "C" fn(*mut c_void, *const c_char) -> *mut c_void,
        contexte: *mut c_void,
        affichage: *mut c_void,
        reveil: Rappel,
        donnee_reveil: *mut c_void,
    ) -> Result<Self, String> {
        // SAFETY : signatures recopiées des en-têtes ; les pointeurs passés à mpv vivent pendant l'appel,
        // et `contexte`, `affichage`, `donnee_reveil` aussi longtemps que le programme.
        unsafe {
            let lib = Library::new("libmpv.so.2").map_err(|e| e.to_string())?;
            let creer = appel!(lib, mpv_create, fn() -> *mut c_void);
            let option = appel!(lib, mpv_set_option_string, fn(*mut c_void, *const c_char, *const c_char) -> c_int);
            let initialiser = appel!(lib, mpv_initialize, fn(*mut c_void) -> c_int);
            let creer_rendu = appel!(lib, mpv_render_context_create, fn(*mut *mut c_void, *mut c_void, *mut Parametre) -> c_int);
            let suivre_images = appel!(lib, mpv_render_context_set_update_callback, fn(*mut c_void, Rappel, *mut c_void));
            let suivre_evenements = appel!(lib, mpv_set_wakeup_callback, fn(*mut c_void, Rappel, *mut c_void));
            let commande = appel!(lib, mpv_command, fn(*mut c_void, *const *const c_char) -> c_int);

            let mpv = creer();
            if mpv.is_null() {
                return Err("mpv_create".into());
            }
            for (nom, valeur) in [
                (c"config", c"no"), (c"load-scripts", c"no"), (c"ytdl", c"no"), (c"osc", c"no"),
                (c"input-default-bindings", c"no"), (c"terminal", c"yes"),
                // un fichier « vidéo » qui est en fait une liste n'ouvre pas ce qu'il désigne
                (c"access-references", c"no"), (c"msg-level", c"all=warn"),
                (c"vo", c"libmpv"), (c"hwdec", c"vaapi"), (c"audio", c"no"), (c"sid", c"no"),
                (c"loop-file", c"inf"), (c"panscan", c"1.0"),
                (c"demuxer-max-bytes", c"16MiB"), (c"demuxer-max-back-bytes", c"0"),
            ] {
                verifier(option(mpv, nom.as_ptr(), valeur.as_ptr()), nom)?;
            }
            verifier(initialiser(mpv), c"mpv_initialize")?;

            let mut gl = InitGl { adresse, contexte };
            let mut parametres = [
                Parametre { genre: TYPE_API, donnee: c"opengl".as_ptr() as *mut c_void },
                Parametre { genre: INIT_OPENGL, donnee: (&raw mut gl).cast() },
                Parametre { genre: AFFICHAGE_WAYLAND, donnee: affichage },
                Parametre { genre: 0, donnee: null_mut() },
            ];
            let mut rendu = null_mut();
            verifier(creer_rendu(&mut rendu, mpv, parametres.as_mut_ptr()), c"mpv_render_context_create")?;
            suivre_images(rendu, reveil, donnee_reveil);
            suivre_evenements(mpv, reveil, donnee_reveil);

            let chemin = CString::new(fichier).map_err(|e| e.to_string())?;
            let arguments = [c"loadfile".as_ptr(), chemin.as_ptr(), std::ptr::null()];
            verifier(commande(mpv, arguments.as_ptr()), c"loadfile")?;
            Ok(Self { lib, mpv, rendu })
        }
    }

    /// Vide la file d'événements ; erreur si la lecture ne peut plus continuer.
    pub fn evenements(&self) -> Result<(), String> {
        // SAFETY : l'événement rendu par mpv reste valide jusqu'à l'appel suivant.
        unsafe {
            let attendre = appel!(self.lib, mpv_wait_event, fn(*mut c_void, f64) -> *const Evenement);
            loop {
                let e = &*attendre(self.mpv, 0.0);
                match e.genre {
                    EVENEMENT_AUCUN => return Ok(()),
                    EVENEMENT_ARRET => return Err("mpv arrêté".into()),
                    EVENEMENT_FIN_FICHIER if (*e.donnee).raison == FIN_EN_ERREUR => {
                        return Err("vidéo illisible".into())
                    }
                    _ => {}
                }
            }
        }
    }

    pub fn image_prete(&self) -> Result<bool, String> {
        // SAFETY : contexte de rendu valide, appelé depuis le fil qui dessine.
        unsafe {
            let maj = appel!(self.lib, mpv_render_context_update, fn(*mut c_void) -> u64);
            Ok(maj(self.rendu) & IMAGE_PRETE != 0)
        }
    }

    pub fn dessiner(&self, largeur: i32, hauteur: i32, presenter: impl FnOnce() -> Result<(), String>) -> Result<(), String> {
        let mut cible = Cible { fbo: 0, largeur, hauteur, format: 0 };
        let mut retourner: c_int = 1;
        let mut parametres = [
            Parametre { genre: FBO_OPENGL, donnee: (&raw mut cible).cast() },
            Parametre { genre: RETOURNER, donnee: (&raw mut retourner).cast() },
            Parametre { genre: 0, donnee: null_mut() },
        ];
        // SAFETY : le contexte OpenGL est courant et les paramètres vivent pendant l'appel.
        unsafe {
            let rendre = appel!(self.lib, mpv_render_context_render, fn(*mut c_void, *mut Parametre) -> c_int);
            let signaler = appel!(self.lib, mpv_render_context_report_swap, fn(*mut c_void));
            verifier(rendre(self.rendu, parametres.as_mut_ptr()), c"mpv_render_context_render")?;
            presenter()?;
            signaler(self.rendu);
        }
        Ok(())
    }
}

fn verifier(code: c_int, quoi: &CStr) -> Result<(), String> {
    if code < 0 {
        return Err(format!("{} : erreur mpv {code}", quoi.to_string_lossy()));
    }
    Ok(())
}
