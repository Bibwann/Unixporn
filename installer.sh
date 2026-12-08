#!/usr/bin/env bash
# Pose les liens symboliques de ce dépôt aux endroits attendus par Plasma, systemd et Quickshell.
# Relançable sans risque : un fichier existant qui n'est pas déjà un lien est sauvegardé en .avant-unixporn.
set -euo pipefail
R=$(cd "$(dirname "$0")" && pwd)

lier() {  # $1 source dans le dépôt, $2 destination
    mkdir -p "$(dirname "$2")"
    if [[ -e $2 && ! -L $2 ]]; then mv "$2" "$2.avant-unixporn"; fi
    ln -sfn "$R/$1" "$2"
}

lier basti-shell                    ~/.config/quickshell/basti-shell
lier windows                        ~/.config/quickshell/basti-windows
lier windows/kde/Windows11Sombre.colors ~/.local/share/color-schemes/Windows11Sombre.colors
python3 -I "$R/windows/kde/aurorae/generer.py" ~/.local/share/aurorae/themes/Windows11 >/dev/null   # barre de titre Windows 11
lier ui/bin/ui                      ~/.local/bin/ui
lier ui/menu                        ~/.local/share/ui/menu
lier ui/man/ui.1                    ~/.local/share/man/man1/ui.1
for f in "$R"/ui/styles/*; do lier "ui/styles/$(basename "$f")" ~/.local/share/ui-styles/"$(basename "$f")"; done
# Unités systemd copiées (jamais en lien symbolique : `systemctl disable` supprimerait le lien)
copier_unite() {
    mkdir -p "$(dirname "$2")"
    rm -f "$2"
    cp "$R/$1" "$2"
}
copier_unite systemd/basti-shell.service    ~/.config/systemd/user/basti-shell.service
copier_unite systemd/basti-shell-echec.service ~/.config/systemd/user/basti-shell-echec.service
copier_unite systemd/plasma-plasmashell.service.d/basti-shell.conf ~/.config/systemd/user/plasma-plasmashell.service.d/basti-shell.conf
copier_unite systemd/basti-windows.service ~/.config/systemd/user/basti-windows.service
copier_unite systemd/basti-windows-echec.service ~/.config/systemd/user/basti-windows-echec.service
copier_unite systemd/plasma-plasmashell.service.d/basti-windows.conf ~/.config/systemd/user/plasma-plasmashell.service.d/basti-windows.conf

# .desktop : pas de variables dans Exec, on remplace @HOME@ à la copie
copier() { mkdir -p "$(dirname "$2")"; sed "s#@HOME@#$HOME#g" "$R/$1" > "$2"; }
copier ui/applications/style-du-bureau.desktop ~/.local/share/applications/style-du-bureau.desktop
for f in "$R"/ui/systemsettings/*.desktop; do
    copier "ui/systemsettings/$(basename "$f")" ~/.local/share/plasma/systemsettings/externalmodules/"$(basename "$f")"
done

if command -v cargo >/dev/null 2>&1 && [[ -f "$R/basti-shell/bridge/pont-rs/Cargo.toml" ]]; then
    echo "Compilation du pont Rust (basti-pont)…"
    cargo build --release --locked --manifest-path "$R/basti-shell/bridge/pont-rs/Cargo.toml" || true
fi

if command -v cargo >/dev/null 2>&1; then
    echo "Compilation du fond vidéo (basti-fond)…"
    cargo build --release --locked --manifest-path "$R/basti-shell/bridge/fond-rs/Cargo.toml" || true
    echo "Compilation du presse-papiers (basti-presse)…"
    cargo build --release --locked --manifest-path "$R/basti-shell/bridge/presse-rs/Cargo.toml"
    echo "Compilation de la fréquence d'écran (basti-hz)…"
    # écran interne et modes écrits dans l'unité : à adapter sur une autre machine
    if cargo build --release --locked --manifest-path "$R/systemd/ecran-hz/Cargo.toml"; then
        install -Dm755 "$R/systemd/ecran-hz/target/release/basti-hz" ~/.local/bin/basti-hz
        copier_unite systemd/ecran-hz/ecran-auto-hz.service ~/.config/systemd/user/ecran-auto-hz.service
    fi
fi

# fond vidéo de l'écran de verrouillage (rempli par basti-shell/bridge/fond-verrou.sh)
mkdir -p ~/.local/share/plasma/wallpapers
ln -sfn "$R/verrou/fr.basti.videofond" ~/.local/share/plasma/wallpapers/fr.basti.videofond

systemctl --user daemon-reload
echo "Installé. Appliquer le style : ui basti-shell"
echo "Style Windows : polices et fonds à copier depuis un disque Windows à soi avec windows/installer-ressources.sh"
