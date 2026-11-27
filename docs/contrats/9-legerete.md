# Contrat 9 — rendre basti-shell le plus léger possible

Lis d'abord `docs/contrats/00-commun.md`. Tu es seul sur le shell pendant ce contrat.

## Mesure de départ (2026-11-27, avant les contrats 8 et 9)
`qs` : RSS 186 Mo (dont 119 Mo partagés : bibliothèques Qt), 19 threads, CPU au repos ≈ 0 %. Pont Python : 32 Mo. Refais la mesure toi-même au début (le contrat 8 a ajouté du code) :
```
pid=$(systemctl --user show -p MainPID --value basti-shell)
grep -E 'VmRSS|RssAnon|RssFile|RssShmem|Threads' /proc/$pid/status
top -b -n 5 -d 2 -p $pid | grep -E "^ *$pid"
```
Mesure trois états : repos (aucun panneau), après avoir ouvert puis fermé chaque panneau et Personnaliser, et CPU pendant 10 s de repos avec de la musique qui joue s'il y en a (sinon note-le).

## Fichiers autorisés
Tout le shell sauf `bridge/` et `docs/contrats/`. Ne change aucun comportement visible ni aucun réglage : l'apparence et les animations doivent rester identiques (captures avant/après de la barre et de chaque panneau).

## Pistes (à vérifier, garder seulement ce qui gagne vraiment)
- Panneaux, menus contextuels, fenêtre Personnaliser, bulles : créés à la demande (`LazyLoader` de Quickshell ou `Loader`, `active` à l'ouverture) et détruits quelques secondes après la fermeture (sauf si l'animation de fermeture n'est pas finie). Le lanceur peut garder son modèle d'applis en cache si c'est plus fluide ; mesure.
- Aucun `Timer`, `Process`, `FileView` avec relecture, `SystemClock` à la seconde, `ColorQuantizer` ou animation en boucle actifs quand rien ne les affiche (panneau fermé, option coupée, bulle absente). Horloge de la barre à la minute sauf si `barre.secondes`.
- Animations infinies (`loops: Animation.Infinite`) : aucune au repos.
- `Canvas` : remplacer par `Shape` si possible (les jauges) ; sinon ne repeindre que quand la valeur change et que c'est visible.
- `layer.enabled`, `MultiEffect`, ombres : seulement là où c'est visible, désactivés quand masqué.
- Images : `sourceSize` adaptée à la taille d'affichage, `asynchronous: true`, `cache` réfléchi pour les icônes.
- Bindings coûteux recalculés à chaque état du pont (`Kwin.fenetres` arrive à chaque déplacement de fenêtre) : éviter les `filter/map` répétés dans des bindings de délégués ; calculer une fois dans `Kwin`/`Adaptatif`.
- Variables d'environnement du service si elles aident (ex. `QSG_RENDER_LOOP`, `QT_QUICK_BACKEND`) : uniquement si mesuré mieux et sans effet visible ; à proposer dans le rapport (le fichier du service n'est pas à toi).

## Vérification
Mesures avant/après dans le rapport (tableau), captures avant/après identiques, journal sans WARN/ERROR venant du shell, tous les panneaux s'ouvrent encore (IPC).
