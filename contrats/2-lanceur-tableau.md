# Contrat 2 — basti-shell : lanceur + tableau de bord

## Contexte
Lis d'abord `contrats/1-barre.md` (contexte, pont KWin, palette, API) puis le code existant : `shell.qml`, `services/` (Theme, Kwin, Etat), `bar/`. Tu construis deux panneaux qui s'ouvrent **attachés à la barre gauche** : ils sortent du bord droit de la barre en glissant (translation X + fondu, durée `Theme` lente, courbe emphasized), même fond `surface` que la barre, grand rayon côté droit seulement, de sorte que barre + panneau semblent une seule forme. Fermeture : animation inverse, puis la fenêtre devient invisible. Un seul panneau ouvert à la fois (`Etat`).

Ouverture : `Etat.panneau` (`"lanceur"` ou `"tableau"`), alimenté par le bouton logo / l'horloge de la barre, par l'IPC (`qs ipc call panneaux basculer lanceur`) et par le pont (méthodes DBus `Lanceur`, `Tableau` ; la touche Meta appellera `Lanceur`).

## Fichiers autorisés
`modules/lanceur/`, `modules/tableau/`, et dans `shell.qml` uniquement les lignes qui instancient ces deux modules. Rien d'autre (pas `bar/`, pas `services/` sauf nécessité absolue : dis-le dans le rapport).

## Lanceur (`modules/lanceur/`)
- `PanelWindow` couche Overlay, `WlrLayershell.keyboardFocus` exclusif quand ouvert (vérifie le nom exact dans `ref/`), clic hors du panneau ou Échap = fermer.
- Champ de recherche en haut (focus automatique), liste d'applis dessous (`DesktopEntries.applications`, sans les `noDisplay`), filtre insensible à la casse et aux accents sur nom, nom générique, mots-clés ; tri : correspondance au début du nom d'abord. Max ~8 lignes visibles, défilement doux.
- Chaque ligne : icône 32 px, nom, commentaire en `on_surface_variant`. Sélection au clavier (↑ ↓, Entrée = lancer via `execute()`, puis fermer) ; la ligne sélectionnée a un fond `primary_container` qui **glisse** d'une ligne à l'autre (highlight animé), pas un saut.
- Entrées vides : afficher les applis les plus récentes ou toutes triées par nom.

## Tableau de bord (`modules/tableau/`)
Panneau large (~420 px), contenu en cartes `surface_container` arrondies :
- grande horloge (HH:mm, `Rubik` léger, ~64 px) + date longue en français (`Qt.locale("fr_FR")`) ;
- calendrier du mois (grille, jour courant en pastille `primary`, mois précédent/suivant avec flèches, animation de glissement au changement de mois) ;
- lecteur multimédia (`Quickshell.Services.Mpris`) : pochette arrondie, titre, artiste, boutons précédent / lecture-pause / suivant, barre de progression animée ; carte masquée s'il n'y a aucun lecteur ;
- ressources : CPU %, RAM %, température (lis `/proc/stat`, `/proc/meminfo`, `/sys/class/thermal/thermal_zone*/temp` ou hwmon via `FileView` + `Timer` 2 s, seulement quand le panneau est ouvert) en jauges circulaires ou barres arrondies animées, couleurs `primary` / `secondary` / `tertiary`.

## Interdits
Aucune commande git, aucune installation, pas de sudo. Ne lis pas `~/.local/opt/caelestia` ni `~/.local/share/ui-caelestia`. Pas d'API absente de `ref/`. Pas de texte inventé hors interface (pas de faux contenu).

## Vérification
`timeout 8 qs -p /home/basti/.config/quickshell/basti-shell` sans `ERROR`/`WARN` venant de tes fichiers ; puis, shell lancé, ouvre chaque panneau avec `qs -p /home/basti/.config/quickshell/basti-shell ipc call panneaux basculer lanceur` (idem `tableau`), capture `spectacle -b -n -f -o <fichier>.png` et regarde l'image.

## Rapport
Fichiers créés (rôle en une ligne), lignes modifiées dans `shell.qml`, dernière sortie de vérification, ce que montrent les captures, incertitudes.
