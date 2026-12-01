# Contrat 15 : `basti-fond`, fond d'écran vidéo confiné (Rust)

## Contexte
Fedora 44, KWin 6.8 Wayland, GPU Intel (VA-API iHD), écran 3120x2080. Les fonds vidéo viennent du Workshop Wallpaper Engine : contenu non fiable. Objectif : consommer le moins possible.
Dépôt public : aucun chemin `/home/...` en dur (utiliser `$HOME`).

## Périmètre
Créer le crate `basti-shell/bridge/fond-rs/` (binaire `basti-fond`). Rien d'autre.
En-têtes de référence : `basti-shell/ref/mpv/{client,render,render_gl}.h`. Toute constante et structure FFI vient de ces fichiers, pas de mémoire.
Pas de mpv-devel installé : charger `libmpv.so.2` et `libEGL.so.1` à l'exécution (`libloading`). `wayland-sys` (features `egl`, `client`, `dlopen`) fournit `wl_egl_window`. Profil release : lto, codegen-units=1, strip, panic=abort.

## Interface
- `basti-fond liste` : JSON sur stdout, tableau `{"id","titre","fichier","apercu"}` (chemins absolus), vidéos seulement, depuis `$HOME/.local/share/Steam/steamapps/workshop/content/431960/<id>/project.json`.
  Entrée ignorée si : id non numérique, JSON illisible (retirer le BOM), `type` différent de `video` (casse libre) ou absent, `file`/`preview` contenant `/` ou `..`, fichier vidéo absent ou lien symbolique. `apercu` vaut "" si absent.
- `basti-fond jouer <id>` (superviseur, hors bac à sable) : valide l'id avec les mêmes règles, lance `bwrap` qui exécute `basti-fond rendu`. À la ligne `lecture` reçue sur le stdout de l'enfant, crée `$XDG_RUNTIME_DIR/basti-fond.etat` contenant `lecture`. Supprime ce fichier à la sortie de l'enfant et sort avec son code. Supprimer aussi un fichier périmé au démarrage.
- `basti-fond rendu` (dans le bac à sable) : lit `/fond.video`, dessine, écrit `lecture` sur stdout après la première image présentée.

## Bac à sable (essayé : le décodage VA-API fonctionne avec exactement ceci)
`--unshare-all --die-with-parent --new-session --clearenv --ro-bind /usr /usr --symlink usr/lib64 /lib64 --symlink usr/lib /lib --symlink usr/bin /bin --proc /proc --dev /dev --dev-bind /dev/dri/renderD128 /dev/dri/renderD128 --ro-bind /sys/dev/char /sys/dev/char --ro-bind /sys/devices /sys/devices --tmpfs /tmp --ro-bind /etc/ld.so.cache /etc/ld.so.cache --ro-bind /etc/alternatives /etc/alternatives`
plus : la vidéo en lecture seule sur `/fond.video`, le binaire lui-même en lecture seule sur `/basti-fond`, le seul socket Wayland dans un `XDG_RUNTIME_DIR` sur tmpfs, `WAYLAND_DISPLAY`. Ni dossier personnel, ni D-Bus, ni PipeWire, ni réseau.

## Rendu
- Surface `zwlr_layer_shell_v1`, couche `background`, namespace `desktop`, ancrée aux quatre bords, zone exclusive -1, aucun clavier, région d'entrée vide, région opaque pleine. Gérer l'échelle fractionnaire (1,7) : tampon à la taille physique (`wp_viewporter` + `wp_fractional_scale_v1`).
- libmpv : API de rendu OpenGL, avec `MPV_RENDER_PARAM_WL_DISPLAY` pour l'interop VA-API. Options : `vo=libmpv`, `hwdec=vaapi`, `audio=no`, `loop-file=inf`, `config=no`, `load-scripts=no`, `ytdl=no`, `osc=no`, `input-default-bindings=no`, `panscan=1.0`, cache démultiplexeur petit.
- Le rappel de mise à jour de mpv s'exécute sur son fil : il ne fait que réveiller la boucle (lire les règles de fil dans `render.h`). Dessiner sur le fil principal, seulement quand mpv signale une image, cadencé par `wl_surface.frame`. Aucune attente active ni sondage.
- Quitter avec un code non nul si la connexion Wayland tombe, si la surface est fermée ou si mpv échoue.
- La pause est faite de l'extérieur par `systemctl freeze` : rien à coder.

## Interdits
Pas de git, pas de sudo, pas d'installation système. Ne pas lancer `basti-fond jouer` ni `rendu` (cela recouvrirait le bureau réel). Ne rien modifier hors du crate.

## Vérification
`cargo build --release --manifest-path basti-shell/bridge/fond-rs/Cargo.toml` sans avertissement ; `cargo test --manifest-path basti-shell/bridge/fond-rs/Cargo.toml` (tests des règles de rejet de `liste`) ; `basti-shell/bridge/fond-rs/target/release/basti-fond liste`.

## Rapport
Fichiers créés, sortie des trois commandes, ce qui n'a pas été essayé, incertitudes.

## Lectures
Ne lire aucun fichier hors de ce dépôt (ni `~/.cargo`, ni `/usr`, ni le dossier Steam) : l'outil de lecture le refuse et la mission s'arrête. Pour les API des crates, se fier à `cargo build`. Le format de `project.json` est décrit ci-dessus : champs `type`, `title`, `file`, `preview`.
