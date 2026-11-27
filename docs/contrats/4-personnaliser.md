# Contrat 4 — fenêtre « Personnaliser »

Lis d'abord `docs/contrats/00-commun.md`.

## Fichiers autorisés
`modules/personnaliser/` (nouveau) ; dans `shell.qml` l'import et l'instance ; ajout de clés dans `services/Parametres.qml` (`defauts` seulement).

## À produire
Une vraie fenêtre (`FloatingWindow`, titre « basti-shell — Personnaliser », ~900×620, redimensionnable) visible quand `Etat.personnaliser` est vrai ; la fermer remet `Etat.personnaliser = false`. Fond `surface`, barre latérale d'onglets à gauche (icône Material Symbols + libellé, onglet actif sur `primaryContainer` avec un indicateur qui glisse), contenu à droite qui défile, transition animée entre onglets (fondu + léger glissement, selon `Theme.niveauAnim`). Chaque réglage s'écrit immédiatement (`Parametres.ecrire`) : le shell change en direct, pas de bouton « Appliquer ». En bas : « Réinitialiser » (avec confirmation dans la fenêtre).

Composants réutilisables à écrire dans `modules/personnaliser/` : interrupteur animé, curseur avec valeur, liste de choix en pastilles (segmented), sélecteur de couleur (pastilles prédéfinies tirées de la palette + champ hex), ligne de réglage (titre, description courte, contrôle).

Onglets et réglages (clés existantes dans `Parametres.defauts`, lis-les) :
1. **Couleurs** : source (fond d'écran / couleur fixe) ; schéma matugen (`scheme-tonal-spot`, `scheme-vibrant`, `scheme-expressive`, `scheme-fidelity`, `scheme-content`, `scheme-rainbow`, `scheme-fruit-salad`, `scheme-monochrome`, `scheme-neutral`) avec noms lisibles en français ; couleur fixe ; contraste (-1 à 1) ; « l'accent suit l'appli active ». Tout changement de ces clés (sauf le dernier) relance la palette : `Process` sur `bridge/couleurs.sh` (chemin via `Quickshell.shellDir`), avec un indicateur « génération… » ; aperçu de la palette courante (pastilles `primary`, `secondary`, `tertiary`, surfaces).
2. **Barre** : hauteur (32–56), forme (collée / flottante), opacité, transparente sur bureau vide, flou, contenu selon l'appli, afficher titre / tâches / zone de notification, horloge au centre ou à droite, secondes, bouton « montrer le bureau » (aucun / bas-gauche / bas-droite).
3. **Bordures** : rayon des panneaux (0–30), épaisseur de bordure (0–3), couleur de bordure (contour / accent / aucune) ; fenêtres : rayon des coins (0–30), contour, taille d'ombre. Ces trois derniers s'appliquent aussi à KWin : `kwriteconfig6 --file kwinrc --group Round-Corners --key Size N` et `--key InactiveCornerRadius N`, `--key ShadowSize N`, `--key OutlineThickness` (vérifie les clés existantes avec `kreadconfig6`/le fichier `~/.config/kwinrc` groupe `Round-Corners` avant d'écrire) puis `dbus-send --session --type=method_call --dest=org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect string:kwin4_effect_shapecorners`. Note la valeur d'origine de chaque clé KWin avant tes tests et remets-la.
4. **Animations** : niveau (Aucune / Sobre / Expressif / Maximum) avec une petite démo animée qui rejoue à chaque changement (une pastille qui se déplace et change de taille avec les durées/courbes de `Theme`) ; vitesse (0.5× à 2×).
5. **Police** : famille (Rubik, Inter, SF Pro Text, FiraCode Nerd Font — vérifie qu'elles existent avec `fc-list`), taille (11–16).
6. **À propos** : version (commit git courant lu avec `git -C <dossier> log -1 --format=%h` via `Process`, lecture seule autorisée), chemin du fichier de réglages, raccourcis (Meta = lanceur).

## Vérification spécifique
Ouvre la fenêtre par IPC (`call panneaux personnaliser`), capture chaque onglet, change un réglage de chaque onglet et vérifie l'effet sur la barre en capture, puis remets `reglages.json` comme au départ.
