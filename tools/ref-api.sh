#!/usr/bin/env bash
# Copie l'API exacte de la Quickshell installée (qmltypes, qmldir) dans basti-shell/ref/ (ignoré par git).
# À relancer après une mise à jour de Quickshell. Les agents vérifient chaque type et propriété dedans.
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd)
rm -rf "$R/basti-shell/ref"; mkdir -p "$R/basti-shell/ref"
cd /usr/lib64/qt6/qml && find Quickshell \( -name '*.qmltypes' -o -name qmldir \) | cpio -pdm --quiet "$R/basti-shell/ref/"
echo "API copiée : $(qs --version | head -1)"
