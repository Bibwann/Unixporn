//! Surface de fond (layer-shell) sur laquelle mpv dessine, à la taille physique de l'écran.
//! Le programme dort tant que ni Wayland ni mpv n'ont quelque chose à dire.

use crate::mpv::Lecteur;
use libloading::Library;
use std::ffi::{c_char, c_void};
use std::io::{Read, Write};
use std::os::fd::{AsRawFd, IntoRawFd};
use std::os::unix::net::UnixStream;
use wayland_client::globals::{registry_queue_init, GlobalListContents};
use wayland_client::protocol::{wl_callback, wl_compositor, wl_region, wl_registry, wl_surface};
use wayland_client::{delegate_noop, Connection, Dispatch, Proxy, QueueHandle};
use wayland_protocols::wp::fractional_scale::v1::client::{
    wp_fractional_scale_manager_v1::WpFractionalScaleManagerV1,
    wp_fractional_scale_v1::{self, WpFractionalScaleV1},
};
use wayland_protocols::wp::viewporter::client::{wp_viewport::WpViewport, wp_viewporter::WpViewporter};
use wayland_protocols_wlr::layer_shell::v1::client::{
    zwlr_layer_shell_v1::{Layer, ZwlrLayerShellV1},
    zwlr_layer_surface_v1::{self, Anchor, KeyboardInteractivity, ZwlrLayerSurfaceV1},
};
use wayland_sys::egl::{wayland_egl_handle, wl_egl_window};
use wayland_sys::ffi_dispatch;

#[derive(Default)]
struct Etat {
    taille: (i32, i32), // logique, donnée par le compositeur
    echelle: u32,       // en 120es, 0 tant qu'inconnue
    retaillee: bool,
    attente_image: bool,
    fermee: bool,
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Etat {
    fn event(_: &mut Self, _: &wl_registry::WlRegistry, _: wl_registry::Event, _: &GlobalListContents, _: &Connection, _: &QueueHandle<Self>) {}
}

impl Dispatch<ZwlrLayerSurfaceV1, ()> for Etat {
    fn event(etat: &mut Self, surface: &ZwlrLayerSurfaceV1, evenement: zwlr_layer_surface_v1::Event, _: &(), _: &Connection, _: &QueueHandle<Self>) {
        match evenement {
            zwlr_layer_surface_v1::Event::Configure { serial, width, height } => {
                surface.ack_configure(serial);
                etat.taille = (width as i32, height as i32);
                etat.retaillee = true;
            }
            zwlr_layer_surface_v1::Event::Closed => etat.fermee = true,
            _ => {}
        }
    }
}

impl Dispatch<WpFractionalScaleV1, ()> for Etat {
    fn event(etat: &mut Self, _: &WpFractionalScaleV1, evenement: wp_fractional_scale_v1::Event, _: &(), _: &Connection, _: &QueueHandle<Self>) {
        if let wp_fractional_scale_v1::Event::PreferredScale { scale } = evenement {
            etat.echelle = scale;
            etat.retaillee = true;
        }
    }
}

impl Dispatch<wl_callback::WlCallback, ()> for Etat {
    fn event(etat: &mut Self, _: &wl_callback::WlCallback, evenement: wl_callback::Event, _: &(), _: &Connection, _: &QueueHandle<Self>) {
        if let wl_callback::Event::Done { .. } = evenement {
            etat.attente_image = false;
        }
    }
}

delegate_noop!(Etat: wl_compositor::WlCompositor);
delegate_noop!(Etat: ignore wl_surface::WlSurface);
delegate_noop!(Etat: wl_region::WlRegion);
delegate_noop!(Etat: ZwlrLayerShellV1);
delegate_noop!(Etat: WpViewporter);
delegate_noop!(Etat: WpViewport);
delegate_noop!(Etat: WpFractionalScaleManagerV1);

type Pointeur = *mut c_void;

/// Fonctions EGL utilisées (valeurs des constantes : `EGL/egl.h`).
struct Egl {
    _lib: Library,
    affichage: Pointeur,
    surface: Pointeur,
    adresse: unsafe extern "C" fn(*const c_char) -> Pointeur,
    presenter: unsafe extern "C" fn(Pointeur, Pointeur) -> u32,
}

impl Egl {
    fn creer(affichage_wayland: Pointeur, fenetre: Pointeur) -> Result<Self, String> {
        const API_GLES: u32 = 0x30A0;
        const ATTRIBUTS: [i32; 11] = [
            0x3033, 0x0004, // type de surface : fenêtre
            0x3040, 0x0040, // rendu : OpenGL ES 3
            0x3024, 8, 0x3023, 8, 0x3022, 8, // rouge, vert, bleu
            0x3038,
        ];
        const CONTEXTE: [i32; 3] = [0x3098, 3, 0x3038];
        macro_rules! f {
            ($lib:ident, $nom:ident, fn($($t:ty),*) -> $r:ty) => {
                *$lib.get::<unsafe extern "C" fn($($t),*) -> $r>(concat!(stringify!($nom), "\0").as_bytes())
                    .map_err(|e| e.to_string())?
            };
        }
        // SAFETY : signatures d'EGL 1.5 ; les pointeurs Wayland vivent aussi longtemps que le programme.
        unsafe {
            let lib = Library::new("libEGL.so.1").map_err(|e| e.to_string())?;
            let ouvrir = f!(lib, eglGetDisplay, fn(Pointeur) -> Pointeur);
            let initialiser = f!(lib, eglInitialize, fn(Pointeur, *mut i32, *mut i32) -> u32);
            let api = f!(lib, eglBindAPI, fn(u32) -> u32);
            let choisir = f!(lib, eglChooseConfig, fn(Pointeur, *const i32, *mut Pointeur, i32, *mut i32) -> u32);
            let contexte = f!(lib, eglCreateContext, fn(Pointeur, Pointeur, Pointeur, *const i32) -> Pointeur);
            let creer_surface = f!(lib, eglCreateWindowSurface, fn(Pointeur, Pointeur, Pointeur, *const i32) -> Pointeur);
            let activer = f!(lib, eglMakeCurrent, fn(Pointeur, Pointeur, Pointeur, Pointeur) -> u32);
            let intervalle = f!(lib, eglSwapInterval, fn(Pointeur, i32) -> u32);
            let adresse = f!(lib, eglGetProcAddress, fn(*const c_char) -> Pointeur);
            let presenter = f!(lib, eglSwapBuffers, fn(Pointeur, Pointeur) -> u32);

            let affichage = ouvrir(affichage_wayland);
            let (mut config, mut nombre) = (std::ptr::null_mut(), 0);
            if initialiser(affichage, std::ptr::null_mut(), std::ptr::null_mut()) == 0
                || api(API_GLES) == 0
                || choisir(affichage, ATTRIBUTS.as_ptr(), &mut config, 1, &mut nombre) == 0
                || nombre == 0
            {
                return Err("initialisation EGL".into());
            }
            let ctx = contexte(affichage, config, std::ptr::null_mut(), CONTEXTE.as_ptr());
            let surface = creer_surface(affichage, config, fenetre, std::ptr::null());
            if ctx.is_null() || surface.is_null() || activer(affichage, surface, surface, ctx) == 0 {
                return Err("contexte EGL".into());
            }
            // la cadence vient de `wl_surface.frame` : `eglSwapBuffers` ne doit jamais bloquer
            intervalle(affichage, 0);
            Ok(Self { _lib: lib, affichage, surface, adresse, presenter })
        }
    }
}

extern "C" fn adresse_gl(egl: Pointeur, nom: *const c_char) -> Pointeur {
    // SAFETY : `egl` pointe sur l'`Egl` de `lancer`, vivant jusqu'à la fin du programme.
    unsafe { ((*egl.cast::<Egl>()).adresse)(nom) }
}

extern "C" fn reveiller(descripteur: Pointeur) {
    let octet = 1u8;
    // SAFETY : descripteur non bloquant jamais fermé ; un tube plein signifie que le réveil est déjà demandé.
    unsafe { libc::write(descripteur as usize as i32, (&raw const octet).cast(), 1) };
}

pub fn lancer(fichier: &str) -> Result<(), String> {
    let texte = |e: &dyn std::fmt::Display| e.to_string();
    let connexion = Connection::connect_to_env().map_err(|e| texte(&e))?;
    let (globaux, mut file) = registry_queue_init::<Etat>(&connexion).map_err(|e| texte(&e))?;
    let qh = file.handle();
    let compositeur: wl_compositor::WlCompositor = globaux.bind(&qh, 4..=6, ()).map_err(|e| texte(&e))?;
    let coques: ZwlrLayerShellV1 = globaux.bind(&qh, 1..=4, ()).map_err(|e| texte(&e))?;
    let cadreur: WpViewporter = globaux.bind(&qh, 1..=1, ()).map_err(|e| texte(&e))?;
    let echelles: WpFractionalScaleManagerV1 = globaux.bind(&qh, 1..=1, ()).map_err(|e| texte(&e))?;

    let surface = compositeur.create_surface(&qh, ());
    let cadre = cadreur.get_viewport(&surface, &qh, ());
    let _echelle = echelles.get_fractional_scale(&surface, &qh, ());
    let couche = coques.get_layer_surface(&surface, None, Layer::Background, "desktop".into(), &qh, ());
    couche.set_anchor(Anchor::Top | Anchor::Bottom | Anchor::Left | Anchor::Right);
    couche.set_exclusive_zone(-1);
    couche.set_keyboard_interactivity(KeyboardInteractivity::None);
    // les clics traversent jusqu'au bureau
    let vide = compositeur.create_region(&qh, ());
    surface.set_input_region(Some(&vide));
    surface.commit();

    let mut etat = Etat::default();
    while !etat.retaillee || etat.echelle == 0 {
        file.blocking_dispatch(&mut etat).map_err(|e| texte(&e))?;
    }

    let physique = |etat: &Etat| {
        let p = |v: i32| (v as u32 * etat.echelle + 60) as i32 / 120;
        (p(etat.taille.0), p(etat.taille.1))
    };
    let (mut largeur, mut hauteur) = physique(&etat);
    let egl_wayland = wayland_egl_handle();
    // SAFETY : la surface Wayland existe et survit à la fenêtre EGL.
    let fenetre: *mut wl_egl_window = unsafe {
        ffi_dispatch!(egl_wayland, wl_egl_window_create, surface.id().as_ptr().cast(), largeur, hauteur)
    };
    if fenetre.is_null() {
        return Err("wl_egl_window_create".into());
    }
    let affichage: Pointeur = connexion.backend().display_ptr().cast();
    let egl = Box::new(Egl::creer(affichage, fenetre.cast())?);

    let (mut reveil, signal) = UnixStream::pair().map_err(|e| texte(&e))?;
    reveil.set_nonblocking(true).map_err(|e| texte(&e))?;
    signal.set_nonblocking(true).map_err(|e| texte(&e))?;
    let lecteur = Lecteur::ouvrir(
        fichier,
        adresse_gl,
        (&raw const *egl).cast_mut().cast(),
        affichage,
        reveiller,
        signal.into_raw_fd() as usize as Pointeur,
    )?;

    let mut a_dessiner = false;
    let mut annonce = false;
    loop {
        file.dispatch_pending(&mut etat).map_err(|e| texte(&e))?;
        if etat.fermee {
            return Err("surface fermée par le compositeur".into());
        }
        lecteur.evenements()?;
        a_dessiner |= lecteur.image_prete()?;

        if etat.retaillee {
            etat.retaillee = false;
            (largeur, hauteur) = physique(&etat);
            // SAFETY : `fenetre` est valide.
            unsafe { ffi_dispatch!(egl_wayland, wl_egl_window_resize, fenetre, largeur, hauteur, 0, 0) };
            cadre.set_destination(etat.taille.0, etat.taille.1);
            let opaque = compositeur.create_region(&qh, ());
            opaque.add(0, 0, etat.taille.0, etat.taille.1);
            surface.set_opaque_region(Some(&opaque));
            opaque.destroy();
        }

        if a_dessiner && !etat.attente_image {
            a_dessiner = false;
            etat.attente_image = true;
            surface.frame(&qh, ());
            lecteur.dessiner(largeur, hauteur, || {
                // SAFETY : affichage et surface EGL valides, contexte courant sur ce fil.
                if unsafe { (egl.presenter)(egl.affichage, egl.surface) } == 0 {
                    return Err("eglSwapBuffers".into());
                }
                Ok(())
            })?;
            if !annonce {
                annonce = true;
                println!("lecture");
                std::io::stdout().flush().map_err(|e| texte(&e))?;
            }
        }

        file.flush().map_err(|e| texte(&e))?;
        let Some(lecture) = file.prepare_read() else { continue };
        let mut attentes = [
            libc::pollfd { fd: lecture.connection_fd().as_raw_fd(), events: libc::POLLIN, revents: 0 },
            libc::pollfd { fd: reveil.as_raw_fd(), events: libc::POLLIN, revents: 0 },
        ];
        // SAFETY : tableau de deux descripteurs ouverts.
        if unsafe { libc::poll(attentes.as_mut_ptr(), 2, -1) } < 0 {
            let erreur = std::io::Error::last_os_error();
            if erreur.kind() != std::io::ErrorKind::Interrupted {
                return Err(erreur.to_string());
            }
        }
        if attentes[0].revents != 0 {
            lecture.read().map_err(|e| texte(&e))?;
        }
        let mut poubelle = [0u8; 64];
        while matches!(reveil.read(&mut poubelle), Ok(n) if n > 0) {}
    }
}
