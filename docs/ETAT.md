# État de basti-shell — 2026-11-27 16:06

## En place (commité et poussé sur `Bibwann/Unixporn`)
- Compte utilisateur de secours `secours` (Fedora Plasma 100 % stock, groupe `wheel`) en place.
- **Barre du haut** : adaptative, bureaux multiples (comptages fenêtres mis en cache), tâches + menus clic droit, pilule d'indicateurs système (`bar/Indicateurs.qml` : Wi-Fi/Ethernet, volume/muet, batterie %, réglables dans Personnaliser → Système, clic droit vers KCM KDE). `CoinBureau` retiré.
- **Panneau Réglages (`modules/reglages/`)** : curseurs clic/glisser uniquement avec `%`, sous-menus dépliables intégrés + clic droit / `>` / `…` vers KCM KDE (Son : sorties/micro/flux applis ; Wi-Fi : réseaux + mot de passe ; Bluetooth : appareils appairés + batterie ; Batterie : profils Économie/Équilibré/Perf.), accès direct Paramètres système + Personnaliser.
- **Lanceur (`modules/lanceur/Lanceur.qml`)** : texte indicatif, bouton effacer, filtres par catégorie (`Tab` ou clic), calculatrice (`=`) et exécution directe (`>`), pied avec compteur et 4 raccourcis rapides.
- **OSD & alertes batterie (`modules/osd/`)** : bulle volume / muet / micro / luminosité sur touches Fn (sans polling), alertes batterie basse / critique configurables.
- **Personnaliser (`modules/personnaliser/`)** : 10 onglets dont les nouveaux onglets **Fond** (`PageFond.qml`) et **Système** (`PageSysteme.qml` : style des boutons de fenêtre, indicateurs de barre, OSD, alertes batterie).
- **Décoration de fenêtres dynamique** (`ui/styles/basti-shell-couleurs.py`) : thème Aurorae `BastiShell` généré à la volée dans la palette Material You active (3 styles : `pastilles`, `contours`, `mac`), appliqué dans KWin et `ui/bin/ui`.
- **Optimisation mémoire & Pont Rust** : `LazyLoader` dans `shell.qml` (panneaux et Personnaliser chargés à la demande puis déchargés), texture unique dans `Fond.qml`, et pont KWin Rust `basti-pont` (`basti-shell/bridge/pont-rs/`, `zbus`, **3,4 Mo RSS** contre 33 Mo pour `pont.py`).
- **Démarrage** : libération de `KSplash` dans `systemd/basti-shell.service` (supprime le timeout de 30 s au login).
- **Documentation** : `README.md` complet à la racine du dépôt.

## Suite possible
1. Contrat 14 : icônes de `~/Desktop` dessinées par le shell (grille, double-clic, glisser, clic droit).
2. Contrat 10 : applis épinglées dans la barre.
3. Contrat 12 : historique presse-papiers + raccourci capture dans la barre/panneau.
4. Contrat 11 : vue d'ensemble des bureaux/fenêtres.
