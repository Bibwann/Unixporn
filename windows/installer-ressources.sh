#!/usr/bin/env bash
# Copie depuis une installation Windows à soi (partition montée en lecture seule) ce que le style Windows 11
# ne peut pas mettre dans le dépôt public : polices Segoe, fonds d'écran, logos des applis et dossiers (thème BastiWindows).
# Usage : windows/installer-ressources.sh [/chemin/du/disque/Windows]   (défaut : la partition « Windows » montée)
set -euo pipefail
src=${1:-$(lsblk -rno LABEL,MOUNTPOINTS | awk '$1 == "Windows" && $2 != "" {print $2; exit}')}
[[ -n $src && -d $src/Windows/Fonts ]] || { echo "Disque Windows introuvable : le monter (udisksctl mount -b … -o ro) ou donner son chemin." >&2; exit 1; }

polices=~/.local/share/fonts/windows
mkdir -p "$polices"
for f in SegUIVar.ttf SegoeIcons.ttf segmdl2.ttf seguiemj.ttf seguisym.ttf segoeui.ttf segoeuib.ttf segoeuii.ttf \
         segoeuil.ttf segoeuisl.ttf segoeuiz.ttf seguisb.ttf seguisbi.ttf seguili.ttf seguibl.ttf seguibli.ttf; do
    [[ -f $src/Windows/Fonts/$f ]] && install -m 644 "$src/Windows/Fonts/$f" "$polices/$f"
done
fc-cache -f "$polices" >/dev/null

donnees=~/.local/share/basti-windows
mkdir -p "$donnees"
install -m 644 "$src/Windows/Web/Wallpaper/Windows/img0.jpg" "$donnees/fond.jpg"
ecran=$(ls "$src"/Windows/Web/Screen/img100.* 2>/dev/null | head -1 || true)
[[ -n $ecran ]] && install -m 644 "$ecran" "$donnees/verrouillage.${ecran##*.}"
travail=$(mktemp -d)
trap 'rm -rf "$travail"' EXIT
python3 -I "$(dirname "$(readlink -f "$0")")/icones-windows.py" "$src" "$travail"
echo "Polices dans $polices, fonds dans $donnees."
