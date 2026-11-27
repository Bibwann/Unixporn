# Contrat 12 — presse-papiers et captures d'écran

Lis d'abord `docs/contrats/00-commun.md` et `docs/contrats/8-bureaux-clic-droit-flou.md`. Trois autres agents travaillent en parallèle (contrats 10, 11, 13) sur d'autres fichiers.

## Fichiers autorisés
`services/PressePapiers.qml` (nouveau), `modules/pressepapiers/` (nouveau), `modules/captures/` (nouveau), une ligne dans `shell.qml`, clés `pressepapiers.*` et `captures.*` dans `Parametres.defauts`. Le bouton des captures dans les réglages rapides et la touche Meta+V : décris dans ton rapport ce qu'il faut ajouter (le chef de projet le branche dans `modules/reglages/` et le script KWin) ; ton panneau s'ouvre par `Etat.panneau === "pressepapiers"` / `"captures"`.

## 1. Historique du presse-papiers
- Le compositeur expose `ext_data_control` ; `wl-paste` et `wl-copy` sont installés (pas de cliphist). Service `PressePapiers` : `Process` longue durée `wl-paste --watch` qui signale chaque copie (texte ; pour les images, `wl-paste --list-types` puis `wl-paste -t image/png > fichier`), historique dans `~/.local/state/basti-shell/presse-papiers/` (index JSON + fichiers images), `pressepapiers.taille` entrées max (défaut 50), dédoublonnage, option `pressepapiers.actif` (défaut true), exclusion des copies venant de gestionnaires de mots de passe si l'information `x-kde-passwordManagerHint` est dans les types (`wl-paste --list-types`) : ne jamais les enregistrer.
- Panneau (même cadre que le lanceur : `modules/panneau/CadrePanneau.qml`, origine au logo) : recherche, liste (texte tronqué sur 2 lignes, vignette pour les images, date relative), Entrée/clic = remettre dans le presse-papiers (`wl-copy`, ou `wl-copy -t image/png < fichier`) puis fermer, Suppr = retirer l'entrée, « Tout effacer », épingler une entrée (reste en tête, jamais purgée).

## 2. Captures
- Petit panneau « Capture » (ouvert par `Etat.panneau === "captures"`) : Écran entier, Zone, Fenêtre active, Enregistrer l'écran (Spectacle : `spectacle -b -n -f -o <fichier>`, `-r` zone, `-a` fenêtre active ; enregistrement : `spectacle -R` mode d'enregistrement interactif, vérifie les options exactes avec `spectacle --help`), délai 0/3/5 s, dossier `captures.dossier` (défaut `~/Pictures/Screenshots`, créé si besoin), copier dans le presse-papiers (option). Le panneau se ferme avant la capture (attendre la fin de l'animation) pour ne pas apparaître dessus.
- Après capture : notification avec la vignette et actions « Ouvrir » / « Dossier ».

## Vérification spécifique
Copie de test avec `wl-copy "test basti-shell"` puis capture du panneau ; **remets ensuite dans le presse-papiers ce qui y était avant** (sauvegarde avec `wl-paste` au début) et retire l'entrée de test de l'historique. Une capture d'écran entier de test, supprimée ensuite.
