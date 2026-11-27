#!/usr/bin/env bash
# Capture l'écran réel (optionnellement après avoir ouvert un panneau) et en fait une version réduite à lire.
# Usage : tools/capture.sh <nom> [panneau]   panneau = lanceur | tableau | reglages | personnaliser | apercu ...
# Sortie : /tmp/basti-captures/<nom>.png et <nom>-p.png (1400 px de large).
set -euo pipefail
nom=$1; panneau=${2:-}
mkdir -p /tmp/basti-captures
pid=$(systemctl --user show -p MainPID --value basti-shell)
if [[ -n $panneau ]]; then
    if [[ $panneau == personnaliser ]]; then qs ipc --pid "$pid" call panneaux personnaliser
    else qs ipc --pid "$pid" call panneaux basculer "$panneau"; fi
    sleep 1.2
fi
spectacle -b -n -f -o /tmp/basti-captures/$nom.png
[[ -n $panneau && $panneau != personnaliser ]] && qs ipc --pid "$pid" call panneaux basculer "$panneau"
python3 -c "
from PIL import Image; im=Image.open('/tmp/basti-captures/$nom.png'); im.thumbnail((1400,940)); im.save('/tmp/basti-captures/$nom-p.png')"
echo /tmp/basti-captures/$nom-p.png
