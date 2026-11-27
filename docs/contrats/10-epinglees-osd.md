# Contrat 10 — applis épinglées et OSD

Lis d'abord `docs/contrats/00-commun.md` et `docs/contrats/8-bureaux-clic-droit-flou.md` (état actuel). Trois autres agents travaillent en parallèle (contrats 11, 12, 13) sur d'autres fichiers.

## Fichiers autorisés
`bar/Taches.qml`, `bar/Tache.qml` (+ nouveaux fichiers `bar/Epingle*.qml` si utile), `modules/osd/` (nouveau), `modules/personnaliser/PageEpinglees.qml` (nouveau), une ligne dans `shell.qml`, clés dans `Parametres.defauts` (préfixes `epinglees.*`, `osd.*`). L'ajout de l'onglet dans la fenêtre Personnaliser : décris la ligne à ajouter dans ton rapport, le chef de projet branche les onglets.

## 1. Applis épinglées
- Clé `epinglees.applis` : liste d'identifiants `.desktop` (défaut, celle de l'ancienne barre Plasma de Bastien : `org.kde.dolphin`, `brave-browser`, `org.kde.konsole`, `com.discordapp.Discord`, `org.kde.discover`, `systemsettings`, `potify` — vérifie chaque id avec `DesktopEntries.byId`/`heuristicLookup` et ne garde que ceux qui existent).
- Dans la barre, les épinglées apparaissent toujours, à gauche des tâches, fusionnées avec elles : une appli épinglée ouverte n'apparaît qu'une fois (avec l'indicateur d'appli ouverte ; plusieurs fenêtres = plusieurs petits points). Clic sur une épinglée fermée = lancer (`execute()`, avec petite animation de rebond « en cours de lancement » jusqu'à l'apparition de la fenêtre, 10 s max).
- Menu clic droit : « Épingler » / « Désépingler » ajouté au menu existant.
- Réordonner par glisser-déposer dans la barre (animation de déplacement des voisins), ordre sauvegardé dans la clé.
- Option `epinglees.active` (bool, défaut true).
- `PageEpinglees.qml` : liste réordonnable, retirer, ajouter depuis la liste des applis (recherche).

## 2. OSD volume / luminosité
- Une petite fenêtre (couche Overlay, sans zone exclusive, taille = ce qu'elle dessine) qui apparaît quand le volume de la sortie par défaut (Pipewire) ou la luminosité change, quelle que soit la cause (touches du clavier, autre appli) ; disparaît après 1,5 s sans changement. Position `osd.position` : `bas` (défaut, centré au-dessus du bas) | `haut` (sous la barre) | `droite`. Icône + barre de progression animée + pourcentage ; muet = icône barrée et barre grisée. Entrée/sortie animées selon `Theme.niveauAnim`.
- Luminosité : lis `/sys/class/backlight/*/brightness` et `max_brightness` (FileView avec `watchChanges`, ou Process `brightnessctl -m` toutes les 300 ms **uniquement** si le watch ne marche pas sur sysfs — mesure et explique).
- L'OSD de Plasma s'affiche aussi aujourd'hui : trouve comment le désactiver pour le style basti-shell (ex. `kwriteconfig6 --file plasmashellrc`/`kdeglobals` clé OSD, ou `org.kde.osdService`) et **décris la commande dans ton rapport sans l'exécuter** (le chef de projet l'ajoute à `ui`).
- Option `osd.active` (bool, défaut true).

## Vérification spécifique
Captures : barre avec épinglées (dont une ouverte et une fermée), OSD après `wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+` puis remets le volume exact d'origine (lis-le avant avec `wpctl get-volume`, l'état muet aussi : actuellement il peut être à 0 % et muet, remets-le tel quel). Ne lance pas d'appli de l'utilisateur sauf une seule fois pour tester le lancement (Dolphin), et ferme-la ensuite.
