# Contrat 11 — vue d'ensemble des bureaux

Lis d'abord `docs/contrats/00-commun.md` et `docs/contrats/8-bureaux-clic-droit-flou.md`. Trois autres agents travaillent en parallèle (contrats 10, 12, 13) sur d'autres fichiers.

## Fichiers autorisés
`modules/apercu/` (nouveau), une ligne dans `shell.qml`, clés `apercu.*` dans `Parametres.defauts`. Raccourci : le pont ouvre les panneaux par nom ; signale dans ton rapport le nom de panneau que tu utilises (`"apercu"`), le chef de projet ajoute Meta+Tab au script KWin et un bouton dans la barre.

## Contrainte technique
KWin ne fournit pas de capture des fenêtres aux clients (pas de wlr/ext screencopy ; `ScreencopyView` ne marche pas ici). Les fenêtres sont donc des **cartes** (grande icône de l'appli, titre, nom de l'appli, proportions de la fenêtre réelle d'après `largeur`/`hauteur`), pas des miniatures.

## À produire
- Panneau plein écran (ouvert quand `Etat.panneau === "apercu"`) sur fond flouté (`BackgroundEffect.blurRegion` si `panneaux.flouFond`) + voile : une colonne par bureau virtuel (nom du bureau en haut, bureau courant mis en valeur), et dans chaque colonne les cartes des fenêtres de ce bureau, disposées en grille, à l'échelle de leur taille réelle relative à l'écran.
- Clic sur une carte = aller sur ce bureau et activer la fenêtre, puis fermer. Clic milieu = fermer la fenêtre (animation de disparition). Glisser une carte vers une autre colonne = `Kwin.versBureau(id, idBureau)` (la carte suit la souris, la colonne cible s'éclaire, réorganisation animée). Colonne « + » à droite = nouveau bureau (`Kwin.creerBureau`). Clic droit sur un en-tête de bureau = renommer / supprimer.
- Champ de recherche en haut (filtre les cartes par titre/appli, frappe directe sans clic).
- Clavier : flèches pour se déplacer entre cartes, Entrée pour activer, Échap pour fermer, 1-9 pour aller au bureau N.
- Bouton « Aperçu KWin » qui ouvre la vraie vue d'ensemble de KWin avec miniatures (`dbus-send --session --dest=org.kde.kglobalaccel --type=method_call /component/kwin org.kde.kglobalaccel.Component.invokeShortcut string:Overview`) puis ferme le panneau.
- Animations selon `Theme.niveauAnim` : apparition des colonnes en cascade, cartes qui s'envolent depuis leur position dans la barre (niveau 3), fermeture plus rapide.

## Vérification spécifique
Captures avec 1 bureau puis 2 bureaux (crée/supprime un bureau de test comme dans le contrat 8, ne laisse rien), et recherche filtrée (en modifiant temporairement le texte par défaut). Ne ferme ni ne déplace aucune fenêtre de l'utilisateur.
