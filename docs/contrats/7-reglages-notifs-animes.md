# Contrat 7 — réglages rapides et notifications : corrections, fluidité, animations

Lis d'abord `docs/contrats/00-commun.md`.

## Fichiers autorisés
`modules/reglages/`, `modules/notifications/`.

## À faire
1. **Bug : les bulles de notification n'apparaissent pas.** Le shell possède bien `org.freedesktop.Notifications` (vérifie : `busctl --user status org.freedesktop.Notifications | grep Comm` → `qs`), mais `notify-send "Test" "Corps"` n'affiche rien. La fenêtre `Bulles` vient d'être réduite à la taille de son contenu (`implicitHeight` = hauteur de la liste, `visible: vue.count > 0`) pour supprimer une bande floue : trouve pourquoi rien ne s'affiche et corrige, sans réintroduire de fenêtre transparente plus grande que les bulles.
2. **Bulles** : entrée en glissant depuis la droite avec ressort (niveau ≥ 2), barre de temps restant fine en bas de la bulle (se met en pause au survol), icône de l'appli + image si fournie, regroupement visuel si plusieurs bulles de la même appli (niveau 3 : empilement en éventail), glisser pour fermer avec suivi du doigt/de la souris et retour élastique si relâché trop tôt. Bordure selon `Theme.epaisseurBordure`/`couleurBordure`, rayons selon `Theme`.
3. **Centre de notifications** dans le panneau des réglages : section repliable « Notifications » (liste des notifications gardées, regroupées par appli, effacer une / tout effacer, animations d'ajout/retrait), et compteur exposé `Notifs.nonLues` (déjà présent) remis à 0 à l'ouverture du panneau.
4. **Panneau des réglages** : même logique de naissance depuis le bouton alimentation (à droite) que les autres panneaux : coins inversés là où il rejoint la barre, déploiement avec ressort (niveau 2), morphing depuis la taille du bouton + contenu en cascade (niveau 3), fermeture plus rapide. Fenêtre plein écran seulement pendant l'ouverture, `visible: false` une fois fermé. Ajoute un bouton « Personnaliser… » (icône `palette`) qui appelle `Etat.ouvrirPersonnaliser()`.
5. **Fluidité des contrôles** : curseurs qui suivent la souris sans latence (mise à jour du volume limitée à ~30 Hz, valeur affichée immédiate), poignée qui grossit au glisser, tuiles avec transition de couleur + petite icône qui pivote/rebondit à l'activation (niveau ≥ 2) ; vérifie que le volume affiché correspond au volume réel (`wpctl get-volume @DEFAULT_AUDIO_SINK@`) et que l'icône « muet » reflète l'état réel.

## Vérification spécifique
`notify-send` (normal, avec action : `notify-send -A ok=OK "Titre" "Corps"`, critique : `-u critical`) puis captures ; captures du panneau réglages ouvert à chaque niveau d'animation (remets `animations.niveau` d'origine ensuite). Ne déclenche aucune action d'alimentation.
