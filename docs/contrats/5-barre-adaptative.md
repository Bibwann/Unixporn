# Contrat 5 — barre adaptative et animée

Lis d'abord `docs/contrats/00-commun.md`.

## Fichiers autorisés
`bar/` ; `services/Adaptatif.qml` (nouveau) ; ajout de clés dans `services/Parametres.qml` (`defauts` seulement). Pas `modules/`.

## 1. Réglages de la barre (lire `barre.*` dans `Parametres`)
- `hauteur` (via `Theme.hauteurBarre`), `forme` : `collee` (pleine largeur, collée) ou `flottante` (marge `espaceMoyen` autour, coins `rayonGrand`, ombre douce) — transition animée entre les deux.
- `opacite` du fond ; `flou` : quand le fond est translucide, flou d'arrière-plan via `BackgroundEffect.blurRegion` sur la forme de la barre.
- `titre`, `taches`, `tray` : afficher/masquer avec animation (largeur + fondu, pas de saut des voisins).
- `horloge` : `centre` ou `droite` ; `secondes`.
- `boutonBureau` : `aucun` / `bas-gauche` / `bas-droite` → petite fenêtre-coin (12×12 px visuels, invisible jusqu'au survol où elle s'éclaire) dans ce coin de l'écran, clic = `Kwin.montrerBureau()`. Couche Top, sans zone exclusive, taille = ce qu'elle dessine.
- `bordures.epaisseur`/`Theme.couleurBordure` : trait sous la barre (ou autour si flottante).
- `position` : seule `haut` est à gérer ; si la valeur est autre, garde `haut` et signale-le.

## 2. Adaptation à la fenêtre (`services/Adaptatif.qml`, singleton)
- **Transparente sur bureau vide** (`barre.transparenteSurBureauVide`) : `contactFenetre` vrai si une fenêtre non réduite du bureau courant touche la barre (son `y` ≤ hauteur de barre + 4 px, sur le même écran) ou est en plein écran/agrandie. Sans contact : fond de la barre transparent (texte et icônes lisibles : légère ombre portée ou flou), avec contact : fond plein. Fondu doux (`dureeLente`, `courbeDouce`).
- **Couleur de l'appli active** (`couleurs.suivreAppliActive`) : icône de l'appli active → `ColorQuantizer` (`import Quickshell`, vérifie ses propriétés dans `ref/`) → couleur dominante saturée, éclaircie si trop sombre pour le fond sombre → `Theme.accentAppli` (et `"transparent"` si l'option est coupée ou sans fenêtre). Les composants qui utilisent `Theme.primary` doivent animer leur couleur.
- **Contenu selon l'appli** (`barre.contenuSelonAppli`) : la zone du titre devient contextuelle :
  - appli active = un lecteur MPRIS (`Quickshell.Services.Mpris`, correspondance par `identity`/`desktopEntry` du lecteur avec `appli`/`classe` de la fenêtre) → titre du morceau + boutons précédent/lecture/suivant + petite barre de progression ;
  - sinon → icône + nom de l'appli (nom du `.desktop`) en gras, puis le titre de la fenêtre ;
  - transition animée quand l'appli active change (l'ancien contenu glisse et s'efface, le nouveau arrive).

## 3. Animations de la barre (selon `Theme.niveauAnim`)
- Pastille du bureau actif : glisse d'un bureau à l'autre (un seul indicateur qui se déplace et s'étire pendant le trajet, pas des pastilles qui grossissent chacune).
- Tâches : apparition (zoom depuis 0.6 + fondu) et disparition animées, réordonnancement animé (`move`/`displaced`), indicateur d'appli active qui glisse sous l'icône active ; au niveau 3, léger agrandissement au survol (effet « dock ») et rebond de l'icône à l'ouverture d'une nouvelle fenêtre.
- Horloge : les chiffres qui changent défilent verticalement (niveau ≥ 2), fondu au niveau 1.
- Boutons : retour visuel au clic (enfoncement + ondulation au niveau 3).
- Ouverture d'un panneau : le bouton qui l'a ouvert reste en état « actif » (fond `primaryContainer` animé) tant que `Etat.panneau` le désigne.

## Vérification spécifique
Captures : barre avec Konsole agrandie / sans fenêtre (bureau vide via `Kwin.montrerBureau` ou en réduisant), option couleur de l'appli active activée (changer d'appli avec `Kwin.activer`), lecteur MPRIS actif si possible, forme flottante, chaque réglage `barre.*`. Remets `reglages.json` comme au départ.
