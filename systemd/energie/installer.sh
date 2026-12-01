#!/usr/bin/env bash
# Pose les profils d'énergie (à lancer avec sudo). Copie et non lien : tuned ne lit pas les fichiers du dossier personnel.
# Retour en arrière : sudo cp /etc/tuned/ppd.conf.avant-basti /etc/tuned/ppd.conf && sudo systemctl restart tuned tuned-ppd
set -euo pipefail
ici=$(dirname "$(readlink -f "$0")")
[[ -e /etc/tuned/ppd.conf.avant-basti ]] || cp /etc/tuned/ppd.conf /etc/tuned/ppd.conf.avant-basti
install -Dm644 "$ici/basti-eco/tuned.conf" /etc/tuned/profiles/basti-eco/tuned.conf
install -m644 "$ici/ppd.conf" /etc/tuned/ppd.conf
restorecon -R /etc/tuned
systemctl restart tuned tuned-ppd
tuned-adm active
