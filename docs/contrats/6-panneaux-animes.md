# Contrat 6 — panneaux lanceur et tableau de bord : fluidité et animations

Lis d'abord `docs/contrats/00-commun.md`.

## Fichiers autorisés
`modules/panneau/`, `modules/lanceur/`, `modules/tableau/`.

## À faire
1. **Cadre commun** (`modules/panneau/CadrePanneau.qml`) :
   - Le panneau naît de la barre : à l'ouverture il se déploie depuis le bouton qui l'a ouvert (origine de l'animation = position du bouton : lanceur à gauche, tableau au centre ; réglages ne sont pas à toi). Niveau 1 : glissement + fondu ; niveau 2 : déploiement en hauteur avec ressort + contenu qui arrive juste après ; niveau 3 : morphing (la forme part de la taille du bouton, s'élargit puis s'allonge, coins qui s'arrondissent), contenu en cascade.
   - **Coins inversés** (arrondis concaves) là où le panneau rejoint la barre, de sorte que barre + panneau forment une seule forme continue (dessinés avec `Shape`/`PathArc` ou deux petits carrés masqués, couleur `Theme.surface`), qui suivent l'animation.
   - Respecte `Theme.rayonGrand`, `epaisseurBordure`/`couleurBordure`.
   - La fenêtre plein écran (capteur de clic) n'existe que pendant l'ouverture/fermeture ; fermée → `visible: false`. Ajoute un voile très léger (noir 15 % qui apparaît en fondu) derrière le panneau au niveau ≥ 2, réglable plus tard (pas de nouvelle clé nécessaire : utilise niveauAnim).
   - Fermeture : animation inverse, plus rapide (≈ 70 % de la durée d'ouverture).
2. **Lanceur** : entrées de la liste en cascade à l'ouverture (décalage 20–30 ms par ligne, niveau ≥ 2) ; filtrage animé (lignes qui apparaissent/disparaissent/se réordonnent en douceur : `add`/`remove`/`displaced`) ; surbrillance qui glisse avec ressort ; champ de recherche dont la bordure s'illumine au focus ; lancer une appli : l'icône grossit et s'efface, puis le panneau se ferme. Ajoute le défilement doux à la molette.
3. **Tableau de bord** : cartes en cascade à l'ouverture (glissement vers le bas + fondu, décalage 40 ms) ; jauges qui se remplissent depuis 0 à l'ouverture ; chiffres de l'horloge qui défilent ; pochette du lecteur qui fait un fondu enchaîné au changement de morceau ; au niveau 3, léger effet de profondeur au survol des cartes (scale 1.01 + ombre). Corrige le CPU à 0 % à la première lecture (deux échantillons avant d'afficher, ou masque la valeur tant qu'elle n'est pas prête).
4. Vérifie Échap, clic dehors, navigation clavier ↑ ↓ Entrée du lanceur, flèches du calendrier.

## Vérification spécifique
Captures en rafale (toutes les 80 ms) pendant l'ouverture de chaque panneau à chaque niveau d'animation (change `animations.niveau` dans `reglages.json`, puis remets la valeur d'origine).
