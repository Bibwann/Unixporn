# Unixporn — basti-shell & `ui` (Fedora 44, KDE Plasma 6.8, Wayland)

Bureau personnel complet pour KDE Plasma 6 sous Wayland :

- **`basti-shell/`** : shell de bureau écrit de zéro en QML avec Quickshell 0.3.2 par-dessus KWin (`plasmashell` est arrêté sous ce style).
- **`ui/`** : outil en ligne de commande (`ui`) et menu plein écran (`ui menu`, Meta+Maj+U : aperçus animés et réglages de chaque style) pour basculer entre des styles complets (`basti-shell`, `fedora`).
- **`systemd/`** : service utilisateur `basti-shell.service`, service de secours `basti-shell-echec.service` (relance `plasmashell` si le shell tombe), et condition de `plasma-plasmashell.service` (sauté tant que `basti-shell.service` est activé).
- **`tools/`** : scripts de vérification (`verif.sh`), de capture (`capture.sh`) et de copie locale des types Quickshell (`ref-api.sh`).

## Ce que fait `basti-shell`

- **Barre du haut adaptative** (`bar/`) : transparence sur bureau vide, flou d'arrière-plan (`BackgroundEffect.blurRegion`), bureaux virtuels avec création/renommage/suppression inline, liste des fenêtres avec menus contextuels, zone de notification système (`SystemTray`), pilule d'indicateurs réseau / volume / batterie.
- **Panneau Réglages rapides & Notifications** (`modules/reglages/`, `modules/notifications/`) : curseurs son et luminosité au clic/glisser, sous-menus dépliables intégrés (sorties audio, micro, mixeur par application, liste des réseaux Wi-Fi avec saisie de mot de passe, appareils Bluetooth appairés avec batterie, profils d'alimentation UPower), clic droit / bouton `…` vers les modules KDE (`systemsettings kcm_*`), centre de notifications et bulles flottantes.
- **Lanceur** (`modules/lanceur/`) : recherche instantanée d'applications, filtres par catégorie (`Tab`), calculatrice (`= 12*4`, `Entrée` copie dans le presse-papiers), exécution de commande (`> cmd`) et raccourcis rapides.
- **Tableau de bord** (`modules/tableau/`) : grande horloge, calendrier mensuel, lecteur MPRIS, moniteur CPU / RAM / température.
- **OSD & alertes batterie** (`modules/osd/`) : bulle volume / muet / micro / luminosité sur les touches Fn (sans polling), notifications automatiques sur batterie basse et critique.
- **Personnalisation à chaud** (`modules/personnaliser/`, `ui perso` ou `Meta+,`) : couleurs Material You générées depuis le fond d'écran (`matugen`), sélection du fond d'écran, barre, bureaux, panneaux, bordures KWin, 4 niveaux d'animation, police, OSD, alertes batterie et style des boutons de fenêtre.
- **Décoration de fenêtres dynamique** (`ui/styles/basti-shell-couleurs.py`) : génère à la volée le schéma KDE `BastiShell.colors` et le thème Aurorae `BastiShell` (styles `pastilles`, `contours` ou `mac`) assortis aux couleurs du fond.
- **Pont KWin en Rust** (`basti-shell/bridge/pont-rs/`) : binaire `zbus` léger (~3 Mo RSS) qui charge `kwin_script.js`, expose `org.basti.shell` sur DBus et relaie l'état/les actions fenêtres et bureaux en JSON. Repli automatique sur `bridge/pont.py` si non compilé.
- **Mémoire maîtrisée** : panneaux et fenêtre Personnaliser chargés à la demande (`LazyLoader`) puis déchargés après fermeture ; texture unique pour le fond d'écran.

## Prérequis (Fedora 44 KDE)

- `quickshell` (0.3.2 git), `plasma-desktop` / `kwin-wayland`, `brightnessctl`, `wl-clipboard`, `python3` (+ `pillow` pour l'analyse de fond et les captures), `matugen` (`~/.cargo/bin/matugen`).
- Optionnel mais recommandé : `cargo` / `rustc` pour compiler le pont Rust (`basti-pont`), `kwin-effect-roundcorners`, `kwin-effects-better-blur-dx`.
- Polices : `Rubik` (utilisée uniquement dans le shell en `Text.NativeRendering`, jamais en police système KDE), `Inter`, `Material Symbols Rounded`.

## Installation

```bash
git clone https://github.com/Bibwann/Unixporn.git
cd Unixporn
./installer.sh
ui basti-shell
```

`installer.sh` pose des liens symboliques vers le dépôt (avec sauvegarde `.avant-unixporn` si un fichier existe déjà), installe les fichiers `.desktop`, compile `basti-pont` si `cargo` est présent, et recharge systemd utilisateur.

Pour revenir au bureau Fedora KDE d'origine à tout moment :

```bash
ui fedora
```

## Raccourcis par défaut

| Raccourci | Action |
|---|---|
| `Meta` ou `Meta+Espace` | Lanceur d'applications |
| `Meta+A` | Tableau de bord |
| `Meta+N` | Réglages rapides et notifications |
| `Meta+,` | Fenêtre Personnaliser |
| `Meta+1` … `Meta+9` | Aller au bureau 1…9 |
| `Meta+Maj+1` … `9` | Envoyer la fenêtre active vers le bureau 1…9 |
| `Meta+Ctrl+N` / `Meta+Ctrl+W` | Créer / fermer le bureau courant |
| `Meta+Q` | Fermer la fenêtre active |

## Vérification et débogage

```bash
./tools/verif.sh        # état du service, du pont, du script KWin, erreurs QML et RAM
./tools/capture.sh test reglages
```

Ne pas lancer `systemctl --user restart basti-shell` avec un navigateur Chromium/Brave ouvert : la disparition temporaire du serveur de notifications fait planter Brave. Quickshell recharge les fichiers QML à l'enregistrement.
