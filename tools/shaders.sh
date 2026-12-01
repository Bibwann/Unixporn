#!/usr/bin/env bash
# Recompile les shaders du shell (paquet qt6-qtshadertools). Les .qsb sont versionnés.
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd)
for f in "$R"/basti-shell/shaders/*.frag; do qsb-qt6 --qt6 -o "$f.qsb" "$f"; done
