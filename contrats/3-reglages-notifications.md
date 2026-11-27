# Contrat 3 — basti-shell : réglages rapides + notifications

## Contexte
Lis d'abord `contrats/1-barre.md` (contexte, pont KWin, palette, API) puis le code existant : `shell.qml`, `services/` (Theme, Kwin, Etat), `bar/`. Un autre agent construit en parallèle `modules/lanceur/` et `modules/tableau/` : n'y touche pas.

## Fichiers autorisés
`modules/reglages/`, `modules/notifications/`, et dans `shell.qml` uniquement les lignes qui instancient ces deux modules. Rien d'autre. Si la barre doit afficher un indicateur (ex. pastille de notifications non lues), expose une propriété dans ton module et décris dans le rapport ce qu'il faudrait ajouter dans `bar/` ; ne modifie pas `bar/`.

## Réglages rapides (`modules/reglages/`)
Panneau attaché à la barre gauche, en bas (aligné sur le bouton alimentation) : il sort du bord droit de la barre en glissant (translation X + fondu, durée `Theme` lente, courbe emphasized), fond `surface`, grand rayon côté droit, fermeture par Échap / clic dehors / re-clic. Ouvert par `Etat.panneau === "reglages"`.
- Curseurs arrondis animés : volume de la sortie par défaut (`Quickshell.Services.Pipewire`, `PwObjectTracker` requis pour lire/écrire le volume), muet au clic sur l'icône ; luminosité via `brightnessctl` (`Process` : `brightnessctl -m` pour lire, `brightnessctl set N%` pour écrire) ; masquer la luminosité si aucun périphérique.
- Tuiles bascule (pastilles arrondies, couleur `primary_container` quand actives, transition de couleur animée) : Wi-Fi (`nmcli radio wifi` / `nmcli radio wifi on|off`, ou le module `Quickshell.Networking` s'il le permet d'après `ref/`), Bluetooth (`Quickshell.Bluetooth`, adaptateur par défaut, `enabled`), Ne pas déranger (propriété partagée lue par les notifications), Mode nuit (`qdbus`-free : `kwriteconfig6 --file kwinrc --group NightColor --key Active true|false` puis `dbus-send --session --dest=org.kde.KWin --type=method_call /KWin org.kde.KWin.reconfigure`).
- Batterie s'il y en a une (`Quickshell.Services.UPower`), sinon rien.
- Rangée alimentation : verrouiller (`loginctl lock-session`), se déconnecter (`qdbus6 org.kde.Shutdown /Shutdown logout` si `qdbus6` existe, sinon `dbus-send --session --dest=org.kde.Shutdown --type=method_call /Shutdown org.kde.Shutdown.logout`), veille (`systemctl suspend`), redémarrer (`systemctl reboot`), éteindre (`systemctl poweroff`). Redémarrer, éteindre et déconnexion demandent une **confirmation dans le panneau** (le bouton se transforme en « Confirmer ? » 3 s). **Ne déclenche jamais ces actions pendant tes tests.**

## Notifications (`modules/notifications/`)
- `NotificationServer` (`Quickshell.Services.Notifications`) : actions, images, corps en texte enrichi si supporté ; garde les notifications reçues (`tracked = true`).
- Bulles en haut à droite : `PanelWindow` couche Overlay, sans zone exclusive, empilées, entrée en glissant depuis la droite + fondu, sortie en glissant à droite, réorganisation animée des autres bulles. Fond `surface_container`, rayon moyen, icône/appli, titre, corps (3 lignes max), boutons d'action. Disparition après 5 s (urgence critique : reste), pause au survol, clic = action par défaut, glisser vers la droite = fermer.
- Ne pas déranger : aucune bulle, mais la notification est gardée.
- Expose la liste et un compteur de non lues (propriétés d'un singleton ou du module) pour un futur centre de notifications.
- Note : sous Plasma, `org.freedesktop.Notifications` est pris par plasmashell tant qu'une barre Plasma contient une zone de notification. Si ton serveur ne peut pas prendre le nom pendant tes tests, ne touche à rien côté Plasma : signale-le dans le rapport (le chef de projet testera avec les barres Plasma retirées).

## Interdits
Aucune commande git, aucune installation, pas de sudo. Ne lis pas `~/.local/opt/caelestia` ni `~/.local/share/ui-caelestia`. Pas d'API absente de `ref/`. Ne déclenche aucune action d'alimentation. Ne modifie pas la config Plasma/KWin pendant les tests (le mode nuit peut être testé une fois puis remis comme avant).

## Vérification
`timeout 8 qs -p /home/basti/.config/quickshell/basti-shell` sans `ERROR`/`WARN` venant de tes fichiers ; shell lancé : `qs -p /home/basti/.config/quickshell/basti-shell ipc call panneaux basculer reglages`, capture `spectacle -b -n -f -o <fichier>.png` et regarde l'image ; `notify-send "Test" "Bulle basti-shell"` puis capture.

## Rapport
Fichiers créés (rôle en une ligne), lignes modifiées dans `shell.qml`, dernière sortie de vérification, ce que montrent les captures, ce qui manque côté `bar/`, incertitudes.
