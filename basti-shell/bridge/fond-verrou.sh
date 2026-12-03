#!/usr/bin/env bash
# Fond de l'écran de verrouillage. Usage : fond-verrou.sh <id de vidéo Workshop, ou vide> <image fixe>
# L'écran de verrouillage lit le mot de passe : il ne décode jamais le fichier téléchargé, seulement une copie
# ré-encodée une fois dans un bac à sable sans réseau ni dossier personnel.
set -euo pipefail
id=${1:-} image=${2:?image fixe manquante}
dossier=${XDG_DATA_HOME:-$HOME/.local/share}/basti-shell
copie=$dossier/verrou.mp4
memoire=$dossier/verrou.source
mkdir -p "$dossier"
exec 9>"${XDG_RUNTIME_DIR:?}/basti-verrou.lock"
flock 9

regler() { kwriteconfig6 --file kscreenlockerrc --group Greeter "$@"; }
fond_fixe() {
    regler --group Wallpaper --group org.kde.image --group General --key Image "file://$image"
    regler --key WallpaperPlugin org.kde.image
}

source_video=
if [[ -n $id ]]; then
    # la liste applique les règles de rejet (liens, sous-dossiers, project.json démesuré)
    source_video=$("$(dirname "$0")/fond-rs/target/release/basti-fond" liste \
        | python3 -I -c 'import json, sys; print(next((v["fichier"] for v in json.load(sys.stdin) if v["id"] == sys.argv[1]), ""))' "$id")
fi
if [[ -z $source_video ]]; then
    fond_fixe
    exit 0
fi

# le fichier est ouvert une seule fois et on ne travaille plus que sur ce descripteur : un lien posé après la
# liste ne peut pas faire lire autre chose (le chemin doit être le fichier ouvert, et pas un lien)
exec 8<"$source_video"
if [[ -L $source_video || $(stat -c '%d:%i' "$source_video") != "$(stat -L -c '%d:%i' /proc/self/fd/8)" ]]; then
    echo "fond-verrou : la vidéo a changé pendant la lecture, image fixe au verrouillage" >&2
    fond_fixe
    exit 1
fi

empreinte="$id $(stat -L -c '%s %Y' /proc/self/fd/8)"
if [[ ! -s $copie || ! -f $memoire || $(<"$memoire") != "$empreinte" ]]; then
    travail=$(mktemp -d "$dossier/verrou.XXXXXX")
    trap 'rm -rf "$travail"' EXIT
    if ! nice -n 19 bwrap --unshare-all --die-with-parent --new-session --clearenv \
        --ro-bind /usr /usr --symlink usr/lib64 /lib64 --symlink usr/lib /lib --symlink usr/bin /bin \
        --proc /proc --dev /dev --tmpfs /tmp --ro-bind /etc/ld.so.cache /etc/ld.so.cache \
        --ro-bind /etc/alternatives /etc/alternatives \
        --ro-bind /proc/self/fd/8 /entree --bind "$travail" /sortie \
        -- prlimit --as=6000000000 --fsize=400000000 --cpu=900 \
        ffmpeg -nostdin -v error -protocol_whitelist file -i file:/entree -map 0:v:0 -an -sn -dn -map_metadata -1 \
        -vf "fps=30,scale=w='min(1920,iw)':h=-2,format=yuv420p" -t 60 -c:v libx264 -preset medium -crf 22 \
        -movflags +faststart /sortie/verrou.mp4; then
        echo "fond-verrou : conversion impossible, image fixe au verrouillage" >&2
        fond_fixe
        exit 1
    fi
    mv -f "$travail/verrou.mp4" "$copie"
    printf '%s' "$empreinte" >"$memoire"
fi

regler --group Wallpaper --group fr.basti.videofond --group General --key Image "file://$image"
regler --group Wallpaper --group fr.basti.videofond --group General --key Video "file://$copie"
regler --key WallpaperPlugin fr.basti.videofond
