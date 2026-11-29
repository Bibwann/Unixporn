# État de basti-shell — 2026-11-29 01:55

## En place
- Compte utilisateur de secours `secours` (Fedora Plasma 100 % stock, groupe `wheel`) en place.
- **Audit Conseil (Lots A, B et C appliqués)** :
  - **Lot A — Système & Pont KWin** : `installer.sh` copie les unités systemd (plus de symlink supprimé par `systemctl disable`), `ui` vérifie la présence de `basti-shell.service`, remet `plasma-plasmashell.service` en ligne avant `style_*` et retire `police Rubik` de `style_caelestia`. `Etat.lancerAppli`/`lancerEntree` isolent toutes les applis lancées dans `systemd-run --user --scope --slice=app.slice` sans `QSG_RENDER_LOOP`/`MALLOC_ARENA_MAX`. `basti-shell.service` ajoute `Conflicts=plasma-plasmashell.service` et `shell.qml` libère `KSplash` après chargement QML. `pont-rs` gère `SIGTERM`/`SIGINT` via self-pipe, s'abonne à `NameLost` avant `request_name`, nomme/nettoie chaque action temporaire, change de bureau en D-Bus direct, passe `quitterIcone`/`tuerIcone` hors stdin avec cache PID, et relaie le JSON brut sans re-sérialisation. `pont.py` exige `pid > 1`. `kwin_script.js` supprime la tempête IPC (coordonnée `y` relative plafonnée, signaux `keepAboveChanged`/`skipTaskbarChanged`/`outputChanged`, garde `normalWindow` sur `Meta+Q`). `Kwin.qml` ne réassigne `bureaux` que si `(id, nom)` a changé.
  - **Lot B — Bugs UI & Bureau** : actions clic droit `SystemTray` exécutées avant fermeture + rafraîchissement réactif (`MenuContextuel` + `IconeTray`), `Contexte` et `Taches` bornés sans chevaucher l'horloge, `Barre` avec `mask` Wayland + ombre SDF `RectangularShadow` (sans FBO `MultiEffect`), `Bulle` bornée à 320 px, `Bureaux` multi-écran en `LazyLoader`, `CoinBureau` en `WlrLayer.Top` masqué en plein écran avec `mask` discret, `SelecteurCouleur` corrigé (`pastille.color` + `Binding`), `BureauIcones` sécurisé (`mv -nT`, blocage `.`/`..`, `LazyLoader`, `inotifywait` propre), `lister-bureau.py` + `Etat.urlFichier()` résistants aux caractères `# ? %` et non-UTF-8, `couleurs.sh` sérialisé via `flock` + 1 seul fork Python + repli si fond absent, `analyser-fond.py` avec `draft()` + `try/except`, `basti-shell-couleurs.py` atomique + glyphe `restore` recentré, `Lanceur` avec `wl-copy -n --`, index pré-normalisé, scroll clavier fiable, calculatrice sans erreur octale, retour « Copié ! » et état vide, `Bulle` de notification sans clic parasite après glissement + bouton fermer sur les critiques.
  - **Lot C — Perfs & Finitions UX** : `Parametres.qml` avec égalité stricte, debounce 150 ms, `enregistrer()` et fin de l'auto-reload (clé morte `barre.position` supprimée), `Contexte.qml` sans animation 144 FPS sur la barre média, `Osd`/`AlertesBatterie` protégés contre `NaN %`, réarmement intempestif et alerte manquée au boot, `CarteLecteur`/`CarteRessources`/`BoutonRond` fiabilisés (contraste survol Play/Pause, sonde thermique multi-plateforme, pochette en retour sur URL), `Indicateurs` avec point non-lues / icône NPD, `CentreNotifs` marquant lu au dépliage + contraste survol « Tout effacer », `Reglages` Wi-Fi complet (`connectionFailed`, œil mot de passe, Annuler, liste scrollable, « Oublier »), sous-titre NPD corrigé (« Activé »/« Désactivé ») et boutons d'alimentation étiquetés au survol avec confirmation sur la veille.
- **Icônes du bureau natives (`modules/fond/BureauIcones.qml` + `bridge/lister-bureau.py`)**, barre adaptative, panneau Réglages, Lanceur, Tableau de bord, OSD/notifications, Personnaliser (10 onglets), décoration Aurorae `BastiShell` et pont Rust `basti-pont`.

## Audit de robustesse (2026-11-29, relais Sonnet) : corrigé
- Panneaux : `modules/panneau/ChargeurPanneau.qml` (les `LazyLoader` à trois enfants détruisaient le panneau à la fermeture, la capture ne se lançait jamais).
- Bureau : icônes de nouveau affichées (`Loader` QtQuick dans `Fond.qml`) ; « montrer le bureau » n'affiche plus un écran noir (KWin ne reconnaît que des namespaces précis : `desktop`, `dock`, `notification`, `on-screen-display`).
- Notifications : le délai imposé par une appli (en millisecondes) était multiplié par 1000 ; la bulle restait des heures et le shell consommait environ 58 % d'un cœur. Mesuré à 0 tick sur 10 s après correction.
- Données : `Parametres` n'écrase plus un `reglages.json` invalide et fusionne en profondeur ; historique du presse-papiers en 0600, verrouillé, ré-offert seulement s'il s'agit de la sélection perdue ; renommage de `.desktop` (`bridge/renommer-raccourci.py`).
- Lancements : `--expand-environment=no`, `kdeconnect-indicator` et les raccourcis système hors du cgroup du shell.
- `ui basti-shell` n'arrête plus le service ; `Conflicts=` retiré de l'unité (copiée et rechargée) ; Meta+V attribué au presse-papiers.
- Texte externe affiché en `PlainText` ; personnalisation : `police.taille` sur tout le shell, `apparence.densite`, `couleurs.preference`, seuil batterie de la barre.

## Bureau (2026-11-29, non commité)
- `modules/fond/GrilleIcones.qml` : placement libre aimanté (positions dans `~/.local/state/basti-shell/bureau-positions.json`), rectangle de sélection, Ctrl et Maj+clic, glisser d'un groupe, Ctrl+A, flèches, corbeille multiple. Réglage `fond.tailleIcones`.
- Tests souris et clavier : `QT_QPA_PLATFORM=offscreen qmltestrunner-qt6 -input tools/tests`. Déplacement d'icônes constaté sur le bureau réel.
- Glisser au centre d'un dossier déplace, au centre d'une appli ouvre, dépôt depuis Dolphin copie (jamais d'écrasement ; dépôt depuis Dolphin non essayé). Absent : glisser vers une autre fenêtre, copier/coller de fichiers.
- Dossiers : même symbole à la couleur d'accent sur le bureau et dans Dolphin (thème d'icônes `BastiShell`, héritier de Papirus-Dark, généré par `ui/styles/basti-shell-couleurs.py`). Les fenêtres Dolphin déjà ouvertes gardent leurs icônes jusqu'à réouverture.
- Pont : éjection de toutes les partitions et échec de `PowerOff` signalé, sortie si le script KWin ne se charge pas (non essayé avec une clé).

## Position de la barre et animations (contrat 14)
- `barre.position` haut ou bas ; `animations.panneaux`, `animations.notifications`, `animations.courbe`. Barre en haut et en bas vérifiées avec les cinq panneaux.
- Non testé : menus, infobulles et renommage de bureau en bas, barre flottante en bas, rendu en mouvement des styles d'animation, plusieurs écrans. Pas de barre verticale.
- Aussi : seuil de survol du lanceur, palette régénérée même si Personnaliser se ferme, « il y a N min » rafraîchi (non essayés).

## Reste à faire
- Brave (lancé avant l'isolation) tourne dans le cgroup de `basti-shell` : un arrêt du service ou `ui <autre style>` le fermerait.
- Pont Rust : montages faits ailleurs non suivis, abonnement `NameOwnerChanged` trop large.
- « L'accent suit l'appli active » ne fonctionne pas (`ColorQuantizer` ne lit pas `image://icon`).
- Centre de notifications figé quand une appli remplace une notification ; panneaux toujours sur l'écran principal.
- Au-delà de 14 px ou de 1,3× d'espacement, des textes sont coupés : les curseurs sont bornés à ces valeurs.
- Une bulle de notification avec décompte coûte environ 57 % d'un cœur tant qu'elle est affichée (0 sans décompte). `QSG_RENDER_LOOP=basic` de l'unité ne s'applique qu'à partir de la prochaine ouverture de session : remesurer ensuite.
- Caféine sans bouton ; `pont.py` (repli) diverge du pont Rust.
- Vérifié : persistance du presse-papiers après fermeture de la source, OSD luminosité par D-Bus, bureau affiché avec Meta+D.
- Non testé à l'usage : modes de capture, clic sur une entrée du presse-papiers, gestes sur les icônes du bureau, USB, touches Meta et Meta+V.

## Suite possible
1. Tester à l'usage ce qui ne l'est pas (liste ci-dessus). Push seulement avec l'accord explicite de Bastien.
2. Contrat 10 : applis épinglées ; contrat 11 : vue d'ensemble.
