# Contrat 1 — basti-shell : thème + barre verticale gauche

## Contexte
basti-shell est un shell de bureau personnel écrit **de zéro** en QML avec **Quickshell 0.3.2** (build git), qui tourne **par-dessus KWin (Plasma 6.8, Wayland)**, pas sous Hyprland. Plasma garde le fond d'écran ; ses barres sont retirées. Esprit : unixporn, très fluide, sobre, unique. Inspiration de mise en page : une barre verticale fine à gauche (à la Caelestia), mais **aucun code ni asset copié** d'un autre shell.

Dossier de travail : `/home/basti/.config/quickshell/basti-shell/` (dépôt git ; tu ne lances aucune commande git).

## Déjà fait (ne pas modifier)
- `bridge/pont.py` : pont KWin. Il écrit sur stdout une ligne JSON par événement et lit des commandes JSON sur stdin.
  - Événement d'état : `{"type":"etat","bureau":"<id>","bureaux":[{"id","nom"}],"fenetres":[{"id","titre","classe","appli","reduite","active","bureaux":[ids]}]}` (`appli` = nom du fichier .desktop sans extension, peut être vide ; `classe` = resourceClass).
  - Événement de raccourci : `{"type":"basculer","panneau":"lanceur"|"tableau"|"reglages"}`.
  - Commandes (une ligne JSON sur stdin) : `{"cmd":"activer","id":"<id fenêtre>"}`, `{"cmd":"reduire","id":...}`, `{"cmd":"fermer","id":...}`, `{"cmd":"bureau","id":"<id bureau>"}`.
- `bridge/couleurs.sh` : écrit `~/.local/state/basti-shell/couleurs.json`, objet plat de 50 couleurs Material You (`primary`, `on_primary`, `primary_container`, `secondary`, `tertiary`, `surface`, `surface_container`, `surface_container_high`, `surface_container_highest`, `surface_container_low`, `on_surface`, `on_surface_variant`, `outline`, `outline_variant`, `error`, etc.), valeurs `#rrggbb`. Palette actuelle : chaude (primary `#ffb690`, surface `#1a120e`).

## API Quickshell
Version git récente : **ne te fie pas à ta mémoire**. Vérifie chaque type, propriété et signal dans la copie locale `ref/Quickshell/**/*.qmltypes` et `ref/Quickshell/**/qmldir` (copie de `/usr/lib64/qt6/qml/Quickshell`, ne lis rien hors du dossier de travail). Le module `Quickshell.Hyprland` et `ToplevelManager` ne fonctionnent pas ici (KWin) : n'utilise pas. Pas de `GlobalShortcut`.

## À produire (fichiers autorisés : tout sous le dossier de travail sauf `bridge/` et `.git/`)
1. `shell.qml` : `ShellRoot`, une barre par écran (`Variants` sur `Quickshell.screens`). Un `IpcHandler` cible `panneaux` avec `function basculer(nom: string)` qui relaie vers `Etat` (ci-dessous). Prévoir les emplacements (commentés ou composants vides) pour les modules futurs : lanceur, tableau de bord, réglages rapides, notifications.
2. `services/Theme.qml` (singleton `pragma Singleton`) : lit `couleurs.json` avec `FileView` (+ `JsonAdapter` ou `JSON.parse`), recharge à chaud quand le fichier change, valeurs de repli codées en dur (la palette actuelle). Expose les couleurs, polices (`Rubik` pour le texte, `Material Symbols Rounded` pour les icônes — toutes deux installées), rayons (petit 8, moyen 14, grand 22), espacements, et des durées/courbes d'animation communes (rapide 150 ms, normale 280 ms, lente 450 ms ; courbes `Easing.OutCubic` et une courbe « emphasized » en `BezierSpline`).
3. `services/Kwin.qml` (singleton) : lance `python3 <dossier>/bridge/pont.py` via `Process` (chemin relatif au shell, p. ex. `Quickshell.shellDir`), lit stdout avec `SplitParser`, expose `bureau`, `bureaux`, `fenetres`, `fenetreActive`, et les fonctions `activer(id)`, `reduire(id)`, `fermer(id)`, `allerAuBureau(id)` (écriture sur stdin du Process). Relance le pont s'il meurt. Émet un signal `basculer(panneau)` pour les événements de raccourci.
4. `services/Etat.qml` (singleton) : quel panneau est ouvert (`""`, `"lanceur"`, `"tableau"`, `"reglages"`), un seul à la fois ; `basculer(nom)` ; branché sur `Kwin.basculer` et l'IPC.
5. `bar/Barre.qml` + composants dans `bar/` : `PanelWindow` ancré à gauche (haut, bas, gauche), largeur ~52 px, zone exclusive, fond `surface` opaque, aucun bord. De haut en bas :
   - bouton logo (icône Material Symbols, couleur `primary`) qui bascule `lanceur` ;
   - bureaux virtuels : une pastille par bureau, l'actif allongé (hauteur animée) et en `primary`, clic = changer de bureau, molette = bureau suivant/précédent ;
   - fenêtre active : titre en vertical (rotation -90°) tronqué, en `on_surface_variant`, fondu au changement ;
   - barre des tâches : icône de chaque fenêtre ouverte du bureau courant (icône via `DesktopEntries` à partir de `appli`, sinon `classe` en minuscules, sinon icône générique ; `Quickshell.iconPath(...)`). Indicateur d'activité (petit trait `primary` à gauche de l'icône active), opacité réduite si réduite. Clic gauche : activer, ou réduire si déjà active. Clic milieu : fermer. Survol : bulle avec le titre (`PopupWindow`) ;
   - espace flexible ;
   - zone de notification système (`Quickshell.Services.SystemTray`), icônes 18 px, clic gauche = `activate`, clic droit = menu (`display` ou `QsMenuAnchor`) ;
   - heure empilée (HH au-dessus de mm, chiffres en `Rubik` medium), clic = bascule `tableau` ;
   - bouton alimentation (icône), clic = bascule `reglages`.
6. Fluidité : chaque changement d'état est animé (`Behavior` sur couleur, taille, opacité, position) avec les durées/courbes de `Theme`. Survol des boutons : fond `surface_container_high` en fondu et léger arrondi. Aucune animation saccadée ou instantanée.

## Interdits
- Aucune commande git, aucune installation (dnf, pip, npm, cargo), aucun `sudo`.
- Ne pas lire ni copier `~/.local/opt/caelestia`, `~/.local/share/ui-caelestia` ni tout autre shell existant.
- Ne pas toucher à `bridge/`, à la configuration de Plasma/KWin, ni à rien hors du dossier de travail.
- Ne pas inventer d'API : ce qui n'est pas dans les `.qmltypes` n'existe pas.

## Vérification (commande autorisée, exactement)
`timeout 8 qs -p /home/basti/.config/quickshell/basti-shell`
Elle doit se terminer sans aucune ligne `ERROR` ni `WARN` venant de tes fichiers QML (les avertissements internes de Quickshell sans rapport sont tolérés, liste-les). Corrige jusqu'à obtenir une sortie propre.

## Rapport attendu
Fichiers créés, rôle de chacun en une ligne ; la dernière sortie de la commande de vérification (copiée telle quelle) ; ce qui n'a pas pu être fait et pourquoi ; API dont tu n'es pas sûr.
