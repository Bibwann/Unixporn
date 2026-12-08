# Unixporn — bureau personnel de Bastien (Fedora 44, Plasma 6.8, Wayland)

Ce dépôt rassemble tout le bureau personnalisé : **basti-shell** (shell écrit de zéro avec Quickshell 0.3.2 par-dessus KWin), la commande **`ui`** qui bascule entre styles complets, les services systemd et les entrées de menu. `installer.sh` pose des liens symboliques vers ce dépôt : modifier un fichier ici modifie le bureau réel.

## Règles
- L'appeler **Bastien**. Écrire en français.
- Proposer n'est pas trancher : un choix de goût (apparence, comportement, nom) se propose avec une recommandation, Bastien choisit. Ne rien inventer (valeur, ville, nom) : demander.
- Seul compte le vérifié : `tools/verif.sh` + capture relue (`tools/capture.sh`). Ne jamais dire « ça marche » sans l'avoir vu.
- **Jamais `git push` sans l'accord explicite de Bastien, à chaque fois.** Le dépôt GitHub `Bibwann/Unixporn` est **public** : aucun secret, aucune donnée personnelle, aucun chemin `/home/basti` en dur (utiliser `$HOME`, `%h`, `Quickshell.env("HOME")` ou `@HOME@` dans les `.desktop`), aucune image sous droits (le fond Outer Wilds reste hors dépôt).
- Code mort : ce qu'on remplace, on le supprime dans la même tâche.

## Interdits (ils ont déjà cassé le bureau de Bastien)
1. **`systemctl --user restart/stop basti-shell` : interdit.** Couper le service retire le serveur de notifications et fait planter Brave. Quickshell recharge la config seul à chaque enregistrement ; lire le résultat avec `tools/verif.sh`.
2. **La police Rubik ne doit jamais devenir police système** : Qt ne la dessine qu'en `Text.NativeRendering` ; ailleurs elle est invisible (mot de passe de l'écran de verrouillage illisible). Dans le shell, tout `Text`/`TextInput` en Rubik porte `renderType: Text.NativeRendering`.
3. Pas de fenêtre du shell (`PanelWindow`, `PopupWindow`) plus grande que ce qu'elle dessine, sauf capteur de clics plein écran pendant qu'un panneau est ouvert (`visible: false` sinon).
4. Ne pas tuer de processus avec `pkill -f <motif>` : le motif attrape aussi le shell qui lance la commande. Utiliser `pgrep -f 'python3 .*bridge/pont'` puis `kill <pid>`.
5. Ne jamais déclencher veille, extinction, redémarrage, déconnexion, ni fermer une appli de Bastien pendant un test.

## Architecture
- `basti-shell/shell.qml` : point d'entrée. `services/` : singletons (`Theme`, `Parametres`, `Kwin`, `Etat`, `Adaptatif`). `bar/` : barre du haut. `modules/` : panneaux (lanceur, tableau, réglages, notifications, personnaliser, panneau commun, fond).
- `basti-shell/bridge/` : **pont KWin** (KWin n'expose ni fenêtres ni bureaux à Quickshell). `pont.py` possède le nom DBus `org.basti.shell`, charge `kwin_script.js` dans KWin (état des fenêtres, raccourcis globaux), écrit l'état en JSON sur stdout, lit les commandes JSON sur stdin. Lancé et relancé par `services/Kwin.qml`. `couleurs.sh` : palette matugen → `~/.local/state/basti-shell/couleurs.json` + schéma KDE.
- Réglages : `~/.config/basti-shell/reglages.json`, lus/écrits via `Parametres.valeur(cle)` / `Parametres.ecrire(cle, v)` ; toutes les clés et leurs valeurs par défaut sont dans `services/Parametres.qml` (`defauts`). Fenêtre Personnaliser : `ui perso` ou Meta+virgule.
- Sous le style basti-shell, **plasmashell ne tourne pas** (condition dans `systemd/plasma-plasmashell.service.d/basti-shell.conf` : plasmashell démarre dès que `basti-shell.service` n'est pas activé) ; si basti-shell tombe, `basti-shell-echec.service` relance plasmashell en secours.
- `ui/` : commande `ui` (styles `basti-shell`, `fedora` ; `ui retour`, `ui perso`, `ui menu`, `ui regler`), menu plein écran `ui/menu/` (Quickshell à part, Meta+Maj+U, réglages par style dans `~/.config/ui/<style>.conf`), dispositions Plasma `styles/*.js`, page `man ui`, entrées de menu et des Paramètres système.

## API Quickshell
Version git récente : ne jamais se fier à la mémoire. Chaque type, propriété et signal se vérifie dans `basti-shell/ref/Quickshell/**/*.qmltypes` (copie locale : `tools/ref-api.sh`). Sur KWin : pas de `Quickshell.Hyprland`, pas de `ToplevelManager`, pas de `GlobalShortcut`, pas de `ScreencopyView` ; le flou passe par `BackgroundEffect.blurRegion`.

## Où lire
`docs/ETAT.md` état et suite (à réécrire à chaque étape) · `docs/contrats/` contrats de travail (`00-commun.md` d'abord) · `.agents/skills/` méthodes · `README.md` présentation.
