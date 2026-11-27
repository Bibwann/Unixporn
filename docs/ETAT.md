# État de basti-shell — 2026-11-27 15:25

## En place (commité)
Barre en haut (adaptative, menus clic droit tâches/tray/bureaux, bureaux multiples), lanceur, tableau de bord, réglages rapides + centre de notifications, bulles, fenêtre Personnaliser (`ui perso`, Meta+virgule), 4 niveaux d'animation, flou du fond en option, raccourcis globaux dans le script KWin, fond d'écran dessiné par le shell (`modules/fond`), pont KWin `bridge/pont.py` (relais propre au rechargement).

## Situation provisoire en cours
- plasmashell est relancé **en secours** (fichier `$XDG_RUNTIME_DIR/basti-shell-secours`) pour garder les icônes du bureau, et le fond du shell est coupé (`fond.parLeShell: false` dans `~/.config/basti-shell/reglages.json`).
- Quand les icônes du bureau seront dans le shell (contrat 14) : `rm $XDG_RUNTIME_DIR/basti-shell-secours`, retirer `fond.parLeShell`, `systemctl --user stop plasma-plasmashell`.
- Un bureau « Desktop 3 » existe : demander à Bastien s'il l'a créé.

## À faire (choix de Bastien du 2026-11-27)
1. Contrat 14 (à écrire) : icônes de `~/Desktop` dessinées par le shell (grille, double-clic, glisser, clic droit).
2. Contrat 15 (à écrire) : pont en **Rust** (zbus, même protocole JSON stdin/stdout, mêmes méthodes DBus) pour remplacer `pont.py` (32 Mo → ~3 Mo).
3. Contrats 10 à 13 (écrits) : épinglées + OSD, vue d'ensemble, presse-papiers + captures, fond/météo/batterie/énergie — en parallèle.
4. Contrat 9 (écrit) : légèreté, en dernier (pic mémoire de 1,4 Go vu pendant les tests des agents : à mesurer).
5. Dépôt public `github.com/Bibwann/Unixporn` (vide) : tout rassembler dans `~/Desktop/ProjectGit/Unixporn` (`basti-shell/`, `ui/`, `systemd/`, `installer.sh` à liens symboliques, chemins `$HOME`, sans le fond Outer Wilds). **Push seulement avec l'accord explicite de Bastien.**

## Règles apprises
- Jamais `systemctl --user restart/stop basti-shell` pendant le travail : Brave plante quand le serveur de notifications disparaît. Le shell se recharge seul à l'enregistrement.
- Rubik : invisible en Qt hors NativeRendering → jamais police système (verrouillage cassé).
- Tests `qs -p` séparés : ils prennent le nom DBus du pont ; le vrai pont le reprend ensuite.
