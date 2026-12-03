# État de basti-shell — 2026-12-02

## Robustesse (2026-12-02, commit `a9c8735`)
Corrigé et vérifié en écran virtuel avec une copie de test, sauf mention.
- **`services/Parametres.qml`** : un `reglages.json` dont la racine n'est pas un objet (`[]`, `null`, nombre) ou dont le texte est cassé passe en « illisible » : aucune écriture tant qu'il n'est pas corrigé. Un fichier vide en cours d'exécution est ignoré (un éditeur ou un script le réécrit) ; avant, la copie en mémoire repartait de zéro et le prochain changement écrasait le reste. Une valeur de type différent de son défaut (`"abc"` pour une taille) retombe sur le défaut, et `memeType` en est la règle. Une copie `reglages.json.bak` est faite au premier chargement valide ; elle n'existe qu'après le prochain démarrage du shell.
- **`services/Kwin.qml`** : un événement du pont qui n'est pas un objet, ou dont `fenetres`, `bureaux` ou `panneau` n'ont pas le bon type, est ignoré. Lu et chargé, pas provoqué.
- **`services/Etat.qml`** : la touche Copilot réglée sur « copilot » ne se rappelle plus sans fin.
- **`systemd/plasma-plasmashell.service.d/basti-shell.conf`** : plasmashell est sauté si `basti-shell.service` est activé (sauf fichier témoin de secours), et non plus selon `~/.config/ui-style`. Unité désactivée ou supprimée à la main : plasmashell démarre, le bureau n'est jamais sans shell ni avec deux. Condition essayée sur cette session (elle saute plasmashell, shell actif). `ui basti-shell` désactive l'unité si son démarrage échoue, sinon la condition empêcherait plasmashell de prendre le relais. Chemin d'échec non essayé.
- **`bridge/couleurs.sh`** : tous les appels `python3` en mode isolé (`-I`).
- **`bar/CoinBureau.qml`** : les languettes Bureau et Aperçu ne se cachent que si la fenêtre active est en plein écran. Elles avaient disparu après un clic sur Aperçu puis Bureau ; ni l'Aperçu de KWin ni « montrer le bureau » ne les cachent sur cette session, la cause reste inconnue et le correctif n'est pas prouvé.
- **Reste** : course du presse-papiers (`presse-rs`, pouvant enregistrer un secret) ; écran absent dans `Grappe.qml` ; écriture de luminosité en boucle si la lecture échoue.

## Bouton Bureau et dossiers du bureau (2026-12-03)
- Le bouton Bureau réduit les fenêtres lui-même (`montrerBureau` dans `pont-rs`, comme le repli Python) au lieu d'appeler « Afficher le bureau » de KWin : celui-ci rend toutes les fenêtres dès qu'une fenêtre apparaît. Un dossier ou une appli lancé depuis le bureau y reste seul ; un second clic rend les fenêtres réduites.
- Les dossiers du bureau s'ouvrent avec `dolphin --new-window` (Dolphin ne fait qu'activer un dossier déjà ouvert).
- Piège : recharger le QML ne relance pas le pont. Après avoir recompilé `basti-pont`, relancer seulement le pont (`pgrep -f release/basti-pont` puis `kill <pid>` ; `Kwin.qml` le relance), jamais le service.
- Vérifié dans un KWin virtuel : après le clic, une 3e fenêtre lancée apparaît seule, les deux autres restent réduites ; clic suivant : tout est rendu. Pas essayé sur le vrai bureau.

## Options de personnalisation ajoutées (2026-12-03)
- Panneaux > notifications : « Ne pas déranger » gardé dans `reglages.json` (`notifications.nePasDeranger`, lu par `Notifs.qml`, basculé par `Notifs.basculerNePasDeranger()`), « Texte dans les bulles » (`notifications.apercu`), « Son des notifications » (`notifications.son`, `canberra-gtk-play`).
- Vérifié : aucune erreur QML après rechargement ; la clé s'écrit et se relit. Pas vu à l'écran : bulle masquée en mode silence, son.
- Pas fait (audit des 4 agents) : barre sur l'écran principal seul (un seul écran ici, impossible à tester), thème clair (la palette est sombre seulement : choix de conception), raccourcis éditables, nombre de résultats du lanceur, actions d'énergie à l'inactivité, dock, widgets.

## Audit de sécurité par 4 agents (2026-12-03) : corrigé
- Corrigé : état des fenêtres refusé s'il ne vient pas de KWin dans `pont.py` (le pont Rust le faisait déjà) ; `Basculer` limité aux panneaux des raccourcis (deux ponts, test Rust qui relit `kwin_script.js`) ; code à usage unique passé par l'environnement et non plus par argv (`Bulle.qml`) ; liens `<a>` des notifications limités à `http(s):` ; `~/.config/basti-shell` et `~/.local/state/basti-shell` en 700 ; `fond-verrou.sh` travaille sur un descripteur ouvert une fois (plus de lien posé entre la liste et `bwrap`) ; `cargo build --locked` dans `installer.sh` ; `capture.sh` écrit dans `$XDG_RUNTIME_DIR` (700) et refuse un nom douteux ; `analyser-fond.py` refuse les images de plus de 100 Mpx.
- Pas fait, faible : le même lien remplaçable pour la vidéo Workshop jouée par `basti-fond` (lecture seule, sans réseau) ; pids de `tuer` non limités à l'état de KWin ; presse-papiers sans marqueur de gestionnaire de mots de passe enregistré en clair ; `ui` ouvre `~/.themes` et les icônes aux applis Flatpak ; le pont Python peut être délogé de son nom D-Bus.
- Non vérifié : notifications et presse-papiers visibles sur l'écran verrouillé (à tester par Bastien, session verrouillée) ; `mpv.rs`, `rendu.rs` (FFI `unsafe`) et la fin de `pont-rs` pas relus.

## Consommation (mesurée le 2026-12-02, commit `9346d80`)
- **Shell au repos** (écran virtuel isolé, 45 s) : `qs` 100 Mo, 0,02 % de processeur, 2,3 réveils/s ; `basti-pont` 1,4 Mo, 4 réveils/s.
- **Shell réel pendant l'usage** (30 s, Brave et Discord ouverts) : `qs` 159 Mo en mémoire partagée équitablement (273 Mo résidents, 20 Mo en swap), 0,43 %, 40 réveils/s (principalement le fil principal et deux fils Wayland, probablement des événements de souris et d'affichage ; non isolé) ; `basti-fond` gelé, 0 % ; D-Bus calme (moins de 1 message/s).
- **Plus gros consommateur du bureau** : `kwin_wayland`, 7,4 % et 497 réveils/s pendant l'usage, écran à 120 Hz, profil d'énergie « performance » au moment de la mesure (secteur branché). Effets actifs en plus du minimum : `better_blur_dx` (flou) et `kwin4_effect_shapecorners` (coins arrondis des fenêtres). Leur coût propre n'est pas mesuré : choix de goût, laissés tels quels.
- **Corrigé** : les `inotifywait` du bureau et du témoin caméra meurent avec le shell (`setpriv --pdeathsig TERM`). Avant, un shell tué (`kill -9`, plantage, test coupé) les laissait vivre : 16 orphelins de 17 h trouvés et arrêtés. Vérifié en écran virtuel (0 restant après `kill -9`) et sur le shell réel (les deux sont repartis).
- **Non essayé** : coupure du flou ou des coins arrondis pour mesurer leur coût ; 60 Hz sur secteur ; sondage des widgets de bureau (aucun posé pendant la mesure).

## Audit de robustesse par 6 juges agy (2026-12-02, après le commit `a9c8735`)
3 juges « robustesse actuelle » (notes 5, ?, 5), 3 « robustesse dans le temps » (6, ?, ?). Rapports : `~/.cache/agy-delegue/20261202-1111*-juge.md`. Chaque juge n'a lu qu'une tranche ; les fichiers Rust de `bridge/` ne sont presque pas passés.
- **Corrigé** (écran virtuel avec de fausses pannes, sauf mention) :
  - luminosité : une lecture non numérique ne donne plus `NaN` (qui relançait `brightnessctl` sans fin) dans `Catalogue.qml` et `Reglages.qml` ; vérifié avec un faux `brightnessctl` qui répond `abc` ;
  - pont KWin mort : fenêtres, aperçu, verrou et bureau affiché remis à zéro, relance après 1 s puis 2 s, 4 s… jusqu'à 30 s, remise à 1 s si le pont a tenu 30 s ; vérifié en tuant le pont (1 s puis 2 s ; les paliers suivants ne sont pas observés) ;
  - fond vidéo : `echecs` remis à 0 après une minute de lecture (`FondAnime.qml`) ; lu, non essayé en écran virtuel ;
  - `bureau-positions.json` : racine non objet rejetée avec un avertissement ; vérifié avec `null` ;
  - `ecran-auto-hz.service` : `StartLimitBurst=5` par minute et `PartOf=graphical-session.target` ; lus par systemd après `daemon-reload` (copie dans `~/.config/systemd/user/`), service non redémarré.
- **Reste, vérifié dans le code** : double clic sur un bouton d'alimentation = confirmation (voulu, à trancher) ; clé de liste `{}` pour les SSID Wi-Fi sensible à un nom comme `constructor` (`Reglages.qml`).
- **Reste, non vérifié** : course `freeze`/`thaw`/`stop` du fond vidéo ; `Drop` absent sur `Lecteur` (`mpv.rs`) ; caféine affichée active si `kde-inhibit` échoue après démarrage ; `ui basti-shell` sans `reset-failed` après 5 échecs ; `installer.sh` interrompu par l'échec d'un build Rust ; `~/Desktop` et `/dev/dri/renderD128` codés en dur ; `desinstaller.sh` absent ; `/etc/tuned/ppd.conf` écrasé ; témoin caméra aveugle après veille ou USB tardif ; aucune reprise centralisée après veille (`PrepareForSleep`) ; types de bulles en chaînes sur 5 fichiers ; pas de test unitaire sur la logique de `Grappe.qml`.

## Analyse globale par 12 juges agy (2026-12-01, non vérifiée sauf mention)
Rapports complets : `~/.cache/agy-delegue/` (12 fichiers `.md` de 18 h 40 environ). Notes : architecture 5-6 sur 10, design 6, ergonomie 5-6, manquements 5. Chaque juge n'a lu qu'une tranche du code.
- Vérifié dans le code : micro non choisissable (seules les sorties audio sont listées) ; taille de police plafonnée à 14 px ; mode nuit écrit dans `kwinrc` au lieu de passer par KWin ; veille, redémarrage et extinction par `systemctl` direct ; deux icônes « close » dans `notifications/Bulle.qml`   (la condition de plasmashell qui ne lisait que `~/.config/ui-style` est corrigée, voir « Robustesse »).
- Architecture : `Etat` et `Catalogue` fourre-tout ; cycle `Flottants`, `Catalogue`, `Mesures` ; `Lanceur.qml` (900 lignes) et `Barre.qml` à découper ; rien de prévu pour un second écran.
- Ergonomie : pas de clavier dans Personnaliser, Réglages et les menus contextuels ; erreur de mot de passe Wi-Fi sans reprise ; sous-menus qui dépassent de l'écran.
- Manquements : choix du micro, VPN et Wi-Fi caché, montage et éjection des clés, changement de morceau par clic sur la barre du lecteur, bouton Économie sans avertissement qu'il arrête le fond vidéo.

## Soir du 2026-12-01
- Ajouté : animation au lancement d'une appli (`modules/lancement/`, réglable dans Animations) ; widget Énergie (batterie, autonomie, profil) ; horloge du tableau centrée ; boutons des coins de la barre cliquables jusqu'au bord (barre collée seulement).
- Lecteur : grande pause, flèches, onde d'avancement animée par sauts de 200 ms (lissée : 8,7 % de processeur ; par sauts : 1,5 % ; arrêtée quand on ne la voit pas).
- Corrigé : barre du lecteur figée au changement de morceau (lecteur web : position relue par `busctl`) ; widget non épinglé passant sous les icônes ; widget restant « tenu » après un glisser interrompu ; bouton « en bulle » rogné au bord des cartes ; clic sur une appli du lanceur ouvrant un fichier ; durée de Caféine décalée par la veille (revérifiée avec un rechargement au milieu).
- Vérifié en écran virtuel : lecteur (flèche suivante, pause, position avec un faux lecteur en retard), empilement au-dessus des icônes avec témoin, animation de lancement, zones des coins. Pas essayé à la main : Énergie (changer de profil), glisser des widgets, coins à la souris.
- Coin haut gauche : choix de Bastien, clic seulement. Vue d'ensemble automatique de KWin coupée sur ce PC (`kwinrc`, `Effect-overview/BorderActivate=9` ; réglage local, absent du dépôt). Pour la remettre : même clé à 7.
- Vidéo gelée : `basti-shell.service` la dégèle et l'arrête quand le shell s'arrête (essayé sur des unités jetables).
- Relecture par 5 juges agy (sécurité, consommation, robustesse, ergonomie, système), sur le code d'avant ce lot et une partie des fichiers seulement. Reste à traiter, non vérifié une par une : voir « Constats des juges ».

## Constats des juges (2026-12-01, à vérifier avant correction)
- Sécurité : course dans `presse-rs` pouvant enregistrer un secret ; PID réutilisé dans `pont-rs` (fermer une icône) ; images de notifications non bornées.
- Robustesse : écran absent dans `Grappe.qml` ; écriture de luminosité en boucle si la lecture échoue (le reste est corrigé, voir « Robustesse »).
- Consommation : `Catalogue.montrer` lit les mesures pour toutes les bulles ; bulles couvertes toujours dessinées ; modèle des témoins de confidentialité recréé à chaque flux audio ; relevés de 2 s pour les seules bulles disque ou gourmande.
- Système : `ui` après 5 plantages laissait les deux shells activés (nouvelle condition de plasmashell, non essayée avec 5 plantages) ; touche Meta au retour à Plasma ; `basti-fond` gelée à l'arrêt du shell ; `basti-hz` sans `PartOf` ; `installer.sh` s'arrête si `presse-rs` ne compile pas.
- Ergonomie : deux bulles de même taille proches ne se séparent plus au glisser ; dossiers et fichiers sans extension ouvrent le dossier parent ; liste Bluetooth coupée à 7 ; bouton « Oublier » Wi-Fi trop petit ; pas de clavier dans Réglages ; pas de choix du micro.

## Après-midi du 2026-12-01
- Ajouté : tuiles Caféine (avec durées) et Mode avion ; batterie des accessoires ; languette « Aperçu » en bas à gauche ; témoin micro / caméra / partage d'écran (`services/Confidentialite.qml`) ; fichiers dans le lanceur ; bulles souples (`shaders/membrane.frag`, recompiler avec `tools/shaders.sh`) ; menu « Ce qui peut devenir une bulle » ; fond vidéo joué dans la vue d'ensemble (pont : événement `apercu`).
- Corrigé : curseurs des réglages (le remplissage s'arrêtait avant la souris), recherche du lanceur en retard d'un caractère, icône de l'appli active figée en engrenage, boutons de coin des bulles hors zone cliquable, bulles par-dessus le plein écran, position des bulles non relue (régression du matin).
- Vérifié en écran virtuel ou session : micro et caméra, curseurs, aperçu (fond gelé / en lecture / gelé). Non essayé à la main : mode avion (simulé seulement), partage d'écran, alerte d'accessoire, ouverture d'un fichier trouvé, glisser des bulles souples, aperçu ouvert par un coin d'écran (non détecté).
- Au repos sans bulle (écran virtuel) : 0,07 % et 2,6 réveils/s ; 4 bulles souples : 0,40 % et 17,6.
- Styles de widgets au choix (Personnaliser > Bulles et widgets) : galets (défaut), bulles de savon, gouttes, épuré (`modules/bulles/Widget.qml`, `Visuel.qml`). En galets et épuré, un widget réglable se tire par sa bande du bas. Au repos, 4 galets : 0,49 % et 20 réveils/s. Corrigé avant installation : le style appliqué au démarrage remettait les widgets en haut à gauche.
- Applis épinglées (`barre.epingles`) : épingler, désépingler, avancer, reculer par le menu de l'icône ; pas de glisser ni de liste dans Personnaliser. Lancement vérifié en écran virtuel (Konsole).
- Touche Copilot : raccourci `Meta+Shift+Launch (3)` enregistré dans KWin, action réglable (Personnaliser > Système, lanceur par défaut). Appui réel à confirmer.
- Écran noir rare dans l'aperçu : non reproduit. Cause supposée, le redémarrage de la vidéo de fond pendant l'effet ; choix de Bastien : la vidéo n'est plus jamais arrêtée, seulement gelée (environ 320 Mo gardés).
- Grappes de petites bulles essayées mais non installées.
- Caféine : coupée par chaque rechargement du shell, corrigé. L'inhibition vit dans l'unité `basti-cafeine` (`kde-inhibit --power --screenSaver`) et le shell la reprend au chargement. Vérifié : tient à travers un rechargement, s'arrête à l'échéance, bloque le verrouillage automatique (session virtuelle avec témoin). Ne bloque pas la mise en veille par le capot.

## Bulles, verrouillage, corrections (2026-12-01)
- Bulles et widgets : `modules/bulles/` (Grappe, BulleInfo, Sillage), `services/{Flottants,Catalogue,Mesures}.qml`, éditeur Personnaliser > Bulles et widgets. Placement dans `~/.local/state/basti-shell/bulles.json`. Rendu, suivi de la meneuse et éditeur vus en écran virtuel avec des mouvements simulés ; glisser réel, molette, clics des bulles et clic droit sur l'alimentation non essayés.
- Écran de verrouillage : `bridge/fond-verrou.sh` ré-encode la vidéo sous `bwrap`, greffon `verrou/fr.basti.videofond`. Vu avec `kscreenlocker_greet --testing` ; verrouillage réel non essayé.
- Bulles : amas par proximité (la plus grosse emmène), pas de chevauchement au lâcher, aimant aux bords, poignée de taille, bouton « bulle » sur les commandes des réglages et les jauges, fermeture groupée dans l'éditeur. Amas, écartement, ajout et fermeture vus en essai simulé.
- Heure (cadran), calendrier et lecture en bulles ; les cartes rectangulaires sortables sont retirées, chaque carte du tableau donne sa bulle.
- Coût au repos (écran virtuel, 4 bulles) : 0,27 % d'un cœur et 29 réveils/s ; sans bulle 0,07 % et 9. Ne pas animer un anneau à chaque relevé (2,7 % et 420 réveils/s).
- Volume et luminosité : tirer l'anneau, molette, ou tirer vertical si bloquée. Cadenas = bulle bloquée sur place (vu en essai simulé ; gestes réels non essayés).
- Barre transparente sur « montrer le bureau » : non vérifiée (l'état retombe aussitôt dans l'écran virtuel, avec ou sans le changement).
- Fond vidéo : « montrer le bureau » vient du pont (les scripts KWin ne l'exposent pas) ; la vidéo joue tant que moins de 85 % de l'écran est caché.
- Icônes des tâches : ne pas sauter la génération de la palette au rechargement (essayé : icônes vides ou en engrenage).
- Barre repliée, un changement de titre n'est plus animé : fenêtre retitrée deux fois par seconde en écran virtuel, shell passé de 4,38 % et 905 réveils/s à 0,38 % et 37.
- Centre de notifications : une notification remplacée par son appli se met à jour (défaut reproduit puis corrigé en écran virtuel).
- Reste : un remplacement ne fait pas réapparaître la bulle si elle est déjà partie (une bulle visible prend le nouveau texte). En session réelle après correctif : shell 0,07 % et 12 réveils/s sur une minute.
- Non fait : Potify v1.0.00.10.

## Rust : presse-papiers, fréquence d'écran, durcissement (2026-12-01 ; commit précédent `ec5e475`)
- `bridge/presse-rs` (`basti-presse`) remplace `presse-papiers.py` : même fichier d'historique et mêmes identifiants. Nouveau : expiration (`pressepapiers.expirationHeures`, 24, Personnaliser > Système ; durée à confirmer par Bastien), copies de plus de 64 Ko sans blocage de 2 s. 15 essais dans un compositeur virtuel ; une copie réelle enregistrée dans la session (10:13). Ré-offre réelle, panneau et réglage non essayés.
- `systemd/ecran-hz` (`basti-hz`) remplace `~/.local/bin/ecran-auto-hz.py` : 28 Mo -> 3 Mo (RSS). Mode vérifié au démarrage ; bascule secteur/profil non essayée. Retour : renommer `ecran-auto-hz.py.avant-2026-12-01` et `ecran-auto-hz.service.avant-2026-12-01`, `systemctl --user daemon-reload && systemctl --user restart ecran-auto-hz`.
- `pont-rs` : `Etat` accepté seulement de KWin, scripts d'action dans `$XDG_RUNTIME_DIR/basti-pont` (0700), suivi D-Bus limité à KWin. `pont.py` (secours) n'a pas ces protections.
- `fond-rs` : `project.json` ordinaire et limité à 1 Mo, `access-references=no`, dossier du socket refermé. Lecture vérifiée dans la session. Les actions de la barre des tâches (nouveau dossier de scripts) ne sont pas essayées.
- Non contrôlé : avis de sécurité des dépendances (`cargo-audit` absent).
- Essais en compositeur virtuel : bus D-Bus sans répertoire de services et `prlimit --core=1:1`, sinon le portail KDE plante en boucle (arrivé une fois).

## Séance du 2026-12-01 (`ec5e475`)
- Batterie : `services/Batterie.qml` lit sysfs chaque seconde tant que Réglages est ouvert (puissance, autonomie, fin de charge jusqu'au seuil du firmware). Vu sur capture en décharge ; branchement et changement de profil non essayés.
- Personnaliser > Avancé : ordre et visibilité des blocs de Réglages, du tableau de bord et des deux côtés de la barre (`disposition.*`). Ordres modifiés vérifiés sur capture ; glisser, flèches, œil et « Par défaut » non essayés à la souris.
- Détails système dépliables sous les jauges, réglage `tableau.detailsOuverts` (Panneaux).
- Notifications : plus de bulles rejouées au rechargement (`lastGeneration`), balises `<html>/<tt>` retirées, `ReferenceError` au clic sur une action corrigée (non rejouée).
- Icônes des tâches et du bureau : vides ou en engrenage par moments, après rechargement. `cache: false` posé dans `Tache.qml` : intermittent, cause non trouvée.
- Profils d'énergie préparés dans `systemd/energie/`, **non installés** (sudo).
- Mesures : shell environ 0,4 % d'un cœur au repos, 7 % avec une bulle affichée ; pont Rust 0.
- Wallpaper Engine : bouton Workshop (non essayé). Scènes et web non pris en charge (choix : pas de web).
- Fond vidéo : `bridge/fond-rs` (Rust, libmpv sur layer-shell, sous `bwrap` sans réseau ni dossier personnel), `services/FondAnime.qml`, réglage `fond.secteur`. Vidéos seulement ; jamais en profil Économie, sur batterie selon `fond.videoSurBatterie` (vrai, choix de Bastien) ; sinon image fixe ; palette calée sur `fond.actuel`. Vu sur capture avec secteur simulé (environ 3 % d'un cœur, 100 Mo PSS, cgroup 200 à 400 Mo) ; branchement réel, Meta+D et verrouillage non essayés. agy a échoué deux fois (permissions), contrat 15.
- 2026-12-01 09:03 : fond de Bastien = image extraite `~/Pictures/Wallpapers/pokemon-cascade.png` (hors dépôt), vidéo 2913091682 sur secteur ; palette adaptée, vue sur capture. Avant : `caelestia.webp`.
- Mémoire : `localsearch-3` masqué (retour : `systemctl --user unmask --now localsearch-3`), rapporteurs DrKonqi arrêtés. Shell 193 Mo (PSS) ; `xdg-desktop-portal-kde` 282 Mo, non traité. plasmashell non mesuré.
- L'icône de Brave revient en engrenage après régénération de la palette.
- Audit par deux agents (2026-12-01) : ergonomie 4,5/10 ; performance 6, sécurité 5,5, code 7,5, robustesse 6,5.
- Puis : pas de relance du rendu après erreur, sortie non choisie (multi-écran), relance à chaque rechargement, `etat` ouvert à tout appelant, presse-papiers sans expiration.
- Démarrage : `liveinst-setup` et `kunifiedpush` retirés (retour : supprimer leurs fichiers dans `~/.config/autostart`, `systemctl --user unmask kunifiedpush-distributor`).
- Services (2026-12-01, demande de Bastien), avec le retour en arrière :
  - KDE Connect : supprimer `~/.config/autostart/org.kde.kdeconnect.daemon.desktop` et `~/.local/share/dbus-1/services/org.kde.kdeconnect.service` ; remettre son lancement dans `shell.qml`.
  - `systemctl --user enable --now power-logger.service battery-log.timer` (journaux conservés).
  - Mica : `[startup] enabled = true` dans son `config.toml`, retirer `Hidden=true` de son fichier autostart.
  - Ollama à la demande : unités utilisateur `ollama.socket`, `ollama-porte.service`, `ollama.service` (hors dépôt), chaîne essayée sur ports libres. **Reste** : `sudo systemctl disable --now ollama.service` puis `systemctl --user start ollama.socket`. Retour : désactiver le socket, réactiver l'unité système.
- Fond vidéo : joue seulement quand on regarde le bureau, gelé sinon, arrêté après 60 s. Socket Wayland restreint (`restreint.rs`) : presse-papiers privilégié, capture, fausse saisie et gestion des fenêtres absents (`wayland-info` dans le bac à sable). Restent visibles : layer-shell, sélection ordinaire, `kde_output_management`. Pas de seccomp.
- Presse-papiers : la ré-offre écrasait une copie faite juste après un vidage (8 pertes sur 12 reproduites, 0 après correction).
- Icônes redemandées après le démarrage et chaque génération du thème (`Adaptatif.icone`).
- Ergonomie : raccourcis listés et deux boutons, ascenseur dans Personnaliser, molette sur son/luminosité/pilule (non essayée), indicateurs dans Barre, boutons de fenêtre dans « Bordures et fenêtres », réinitialisation sur À propos seulement.
- Icônes du bureau : le reste de la division est réparti entre les cases (pas `pasL`/`pasH`), marges égales de 8 px, la dernière colonne et la dernière ligne touchent le bord ; aperçu de la case d'arrivée pendant un glisser. 20 tests (`QT_QPA_PLATFORM=offscreen qmltestrunner-qt6 -input tools/tests`) ; rendu réel non vu.
- Lecteur : retiré de la barre (réglage `barre.contenuSelonAppli` supprimé). Carte du tableau absente sans lecteur actif ou en pause, repliée sur une ligne si le son vient de la fenêtre active, dépliée sinon. Rendu non vu.
- Bouton Workshop : `steam://url/SteamWorkshopPage/431960`. Steam ouvert, le lien est reçu et sa fenêtre est sur le Workshop (vu sur capture, sans pouvoir dire quel lien l'y a menée) ; Steam fermé non essayé.
- À décider avec Bastien : place du titre de l'appli active, bulles déplaçables.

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
- « L'accent suit l'appli active » ne fonctionne pas (`ColorQuantizer` ne lit pas `image://icon`).
- Panneaux toujours sur l'écran principal.
- Au-delà de 14 px ou de 1,3× d'espacement, des textes sont coupés : les curseurs sont bornés à ces valeurs.
- `pont.py` (repli) diverge du pont Rust.
- Vérifié : persistance du presse-papiers après fermeture de la source, OSD luminosité par D-Bus, bureau affiché avec Meta+D.
- Non testé à l'usage : modes de capture, clic sur une entrée du presse-papiers, gestes sur les icônes du bureau, USB, touches Meta et Meta+V.

## Suite possible
1. Tester à l'usage ce qui ne l'est pas (liste ci-dessus). Push seulement avec l'accord explicite de Bastien.
2. Contrat 10 : applis épinglées ; contrat 11 : vue d'ensemble.

## Fonds (2026-12-01)
- Personnaliser sépare Images et Wallpaper Engine ; choisir l'un arrête l'autre. Clics réels sur la page non essayés.
