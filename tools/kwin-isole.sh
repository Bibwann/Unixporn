#!/usr/bin/env bash
# Lance "$@" dans un KWin virtuel (1600×1000, échelle 1) sur un D-Bus privé, capture l'écran virtuel après N s, puis arrête tout.
# Coupé au bout de N+25 s : des services D-Bus lancés à la demande peuvent garder dbus-run-session ouvert.
# Rien ne touche la session : D-Bus à part (le pont du shell testé ne croise pas celui de basti-shell),
# configuration de KWin dans un dossier jetable (sinon il réécrit ~/.config/kwinrc et kwinoutputconfig.json).
# Usage : [KWIN_ISOLE_RC=kwinrc] tools/kwin-isole.sh <nom> <secondes> <commande…>   → $XDG_RUNTIME_DIR/basti-captures/<nom>-p.png
set -u
nom=$1; attente=$2; shift 2
[[ $nom =~ ^[A-Za-z0-9._-]+$ ]] || { echo "nom invalide" >&2; exit 2; }
D=${XDG_RUNTIME_DIR:?}/basti-captures; mkdir -p -m 700 "$D"
exec timeout -k 2 $((attente + 25)) dbus-run-session -- bash -c '
    nom=$1; attente=$2; D=$3; shift 3
    export XDG_SESSION_TYPE=wayland QT_QPA_PLATFORM=wayland KDE_FULL_SESSION=true XDG_CURRENT_DESKTOP=KDE
    conf=$(mktemp -d -p "$XDG_RUNTIME_DIR")
    [[ -n ${KWIN_ISOLE_RC:-} ]] && cp "$KWIN_ISOLE_RC" "$conf/kwinrc"   # réglages de KWin à essayer (décoration…)
    XDG_CONFIG_HOME=$conf kwin_wayland --virtual --width 1600 --height 1000 --scale 1 --socket wayland-isole \
        --no-lockscreen --no-global-shortcuts > "$D/$nom-kwin.log" 2>&1 &
    kw=$!
    for _ in $(seq 40); do [[ -S $XDG_RUNTIME_DIR/wayland-isole ]] && break; sleep 0.25; done
    export WAYLAND_DISPLAY=wayland-isole
    setsid "$@" > "$D/$nom.log" 2>&1 &
    app=$!
    sleep "$attente"
    spectacle -b -n -f -o "$D/$nom.png" >/dev/null 2>&1
    kill -- -$app 2>/dev/null; sleep 0.3; kill $kw 2>/dev/null; wait 2>/dev/null; rm -rf "$conf"
    grep -E "WARN|ERROR" "$D/$nom.log" | grep -v -E "desktopentry|Cannot open|qt.qpa|Layershell screen|connection broke" | sort -u | head -20
    python3 -I -c "
import sys
from PIL import Image
im = Image.open(sys.argv[1]); im.thumbnail((1400, 940)); im.save(sys.argv[2])" "$D/$nom.png" "$D/$nom-p.png" && echo "$D/$nom-p.png"
' _ "$nom" "$attente" "$D" "$@" 2>/dev/null
