# Contrat 14 — position de la barre (haut / bas) et choix d'animations

Lis `AGENTS.md`, puis `docs/contrats/00-commun.md` (pièges), `services/Parametres.qml`, `services/Theme.qml`, `bar/`, `modules/panneau/CadrePanneau.qml`. Le shell tourne en direct et recharge à chaque enregistrement : garde-le chargeable à chaque étape. Beaucoup de fichiers sont modifiés et non commités : ne les annule pas.

## Fichiers autorisés
`basti-shell/{services,bar,modules}/**`, `basti-shell/shell.qml`, `basti-shell/bridge/kwin_script.js`. Pas `modules/fond/GrilleIcones.qml`.

## 1. `barre.position` : "haut" (défaut) | "bas"
En "haut", rendu strictement identique à aujourd'hui. En "bas", tout suit : fenêtre de la barre, ombre, trait et voile ; panneaux (`CadrePanneau` et tout panneau qui a son propre cadre, dont `Reglages`) qui naissent de la barre vers le haut, coins inversés retournés, animation d'ouverture dans le bon sens ; menus contextuels, sous-menus, infobulles et renommage de bureau ouverts au-dessus ; bulles de notification (restent en haut, sans marge de barre) ; OSD au-dessus de la barre ; languette « Bureau » (`CoinBureau`) posée sur le bord intérieur de la barre ; marges des icônes dans `BureauIcones.qml` ; `Adaptatif.contactSur` (le script KWin n'envoie qu'un y plafonné : ajoute la distance au bas de l'écran). Cherche tout autre endroit qui suppose la barre en haut. Réglage exposé dans `modules/personnaliser/PageBarre.qml`. Pas de barre verticale dans ce contrat.

## 2. Animations au choix (page Animations de Personnaliser)
- `animations.panneaux` : "auto" (défaut = comportement actuel selon le niveau) | "glisse" | "deplie" | "morphing" | "fondu" | "zoom".
- `animations.notifications` : "glisse" (défaut, actuel) | "fondu" | "zoom" | "chute".
- `animations.courbe` : "auto" (défaut) | "douce" | "ressort" | "rebond" | "nette", appliquée via `Theme.courbe`/`Theme.rebond`.
- Niveau "aucune" : tout reste instantané. Fermeture cohérente avec l'ouverture. Aucune animation qui tourne au repos. Le panneau Personnaliser montre un libellé clair en français pour chaque choix.

## Interdits
Aucune commande git. Pas de `systemctl restart/stop`, pas de `pkill -f`, pas d'action d'alimentation, pas de fermeture d'appli. Aucune fenêtre plus grande que ce qu'elle dessine (sauf capteur pendant un panneau ouvert). Pas de `wtype`. Ne ferme aucune notification qui n'est pas à toi (`notify-send -p` donne l'id).

## Vérification
`tools/verif.sh 15` sans erreur après chaque lot ; `tools/capture.sh <nom> <panneau>` puis relis l'image, pour la barre en haut et en bas, chaque panneau, un menu si possible, une notification, l'OSD (`busctl --user call org.kde.osdService /org/kde/osdService org.kde.osdService brightnessChanged i 42`). Sauvegarde `~/.config/basti-shell/reglages.json` avant tes essais et remets-le à la fin (Bastien le modifie peut-être en même temps : ne change que tes clés).

## Rapport (60 lignes max)
Fichiers modifiés, clés ajoutées, ce que montrent les captures, ce qui n'est pas testé.
