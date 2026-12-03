#!/usr/bin/env bash
# Capture l'écran réel (optionnellement après avoir ouvert un panneau) et en fait une version réduite à lire.
# Usage : tools/capture.sh <nom> [panneau]   panneau = lanceur | tableau | reglages | personnaliser | apercu ...
# Sortie : $XDG_RUNTIME_DIR/basti-captures/<nom>.png et <nom>-p.png (1400 px de large), dossier en 700.
set -euo pipefail
nom=$1; panneau=${2:-}
[[ $nom =~ ^[A-Za-z0-9._-]+$ && $nom != .* ]] || { echo "nom invalide : lettres, chiffres, . _ - seulement" >&2; exit 2; }
dossier=${XDG_RUNTIME_DIR:?}/basti-captures
mkdir -p -m 700 "$dossier"
pid=$(systemctl --user show -p MainPID --value basti-shell)
if [[ -n $panneau ]]; then
    if [[ $panneau == personnaliser ]]; then qs ipc --pid "$pid" call panneaux personnaliser
    else qs ipc --pid "$pid" call panneaux basculer "$panneau"; fi
    sleep 1.2
fi
spectacle -b -n -f -o "$dossier/$nom.png"
[[ -n $panneau && $panneau != personnaliser ]] && qs ipc --pid "$pid" call panneaux basculer "$panneau"
python3 -I -c "
import sys
from PIL import Image
im = Image.open(sys.argv[1]); im.thumbnail((1400, 940)); im.save(sys.argv[2])" "$dossier/$nom.png" "$dossier/$nom-p.png"
echo "$dossier/$nom-p.png"
