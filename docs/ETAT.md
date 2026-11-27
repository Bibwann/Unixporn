# État de basti-shell — 2026-11-27 16:12

## En place
- Compte utilisateur de secours `secours` (Fedora Plasma 100 % stock, groupe `wheel`) en place.
- **Barre du haut** : adaptative, bureaux multiples (comptages fenêtres mis en cache), tâches (diff sur champs affichés + cache lookup `.desktop`), menus contextuels et infobulles en `LazyLoader` (0 surface Wayland au repos), pilule d'indicateurs système (`bar/Indicateurs.qml`).
- **Bouton retour bureau (`bar/CoinBureau.qml`)** : pilule discrète 34×34 dans le coin bas-droite (configurable `bas-droite` / `bas-gauche` / `aucun` dans Personnaliser → Barre), appelle la bascule propre réduire/restaurer du pont Rust.
- **Panneau Réglages (`modules/reglages/`)** : curseurs clic/glisser avec `%`, sous-menus dépliables intégrés + clic droit / `>` / `…` vers KCM KDE (Son, Wi-Fi + mot de passe, Bluetooth, Batterie / profils UPower), accès direct Paramètres système + Personnaliser.
- **Lanceur (`modules/lanceur/`)** : texte indicatif, bouton effacer, filtres par catégorie (`Tab`), calculatrice (`=`), exécution directe (`>`), raccourcis rapides.
- **Tableau de bord (`modules/tableau/`)** : jauges circulaires vectorielles GPU (`Shape.CurveRenderer` dans `Jauge.qml`, remplace `Canvas` 2D).
- **OSD & alertes batterie (`modules/osd/`)** : bulle volume / muet / micro / luminosité sur touches Fn (sans polling), alertes batterie basse / critique.
- **Personnaliser (`modules/personnaliser/`)** : 10 onglets dont **Fond** (`PageFond.qml`) et **Système** (`PageSysteme.qml`).
- **Décoration de fenêtres dynamique** (`ui/styles/basti-shell-couleurs.py`) : thème Aurorae `BastiShell` généré dans la palette Material You active (`pastilles`, `contours`, `mac`).
- **Optimisation & Pont Rust** : `LazyLoader` sur panneaux, menus, bulles et Personnaliser ; texture unique dans `Fond.qml` ; déduplication JSON dans `kwin_script.js` ; pont KWin Rust `basti-pont` (`~3,4 Mo RSS`).
- **Nettoyage** : 5 fichiers `SKILL.md` vides (`.agents/`, `.claude/`), caches `__pycache__` et captures temporaires retirés.

## Suite possible
1. Commiter et pousser ce lot (avec l'accord de Bastien).
2. Contrat 14 : icônes de `~/Desktop` dessinées par le shell.
3. Contrat 10 : applis épinglées dans la barre.
4. Contrat 12 : historique presse-papiers + bouton capture rapide.
5. Optionnel : supprimer les anciens contrats déjà terminés (`docs/contrats/1-barre.md`..`9-legerete.md`) et `ui-caelestia` si Bastien n'utilise plus Caelestia.
