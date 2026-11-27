# Contrat 13 — fond d'écran, météo, batterie, énergie

Lis d'abord `docs/contrats/00-commun.md` et `docs/contrats/8-bureaux-clic-droit-flou.md`. Trois autres agents travaillent en parallèle (contrats 10, 11, 12) sur d'autres fichiers.

## Fichiers autorisés
`modules/personnaliser/PageFond.qml` (nouveau), `modules/tableau/CarteMeteo.qml` (nouveau) + l'insertion de cette carte dans `modules/tableau/Tableau.qml`, `services/Meteo.qml` et `services/Energie.qml` (nouveaux), `modules/alertes/` (nouveau), une ligne dans `shell.qml`, clés `fond.*`, `meteo.*`, `energie.*` dans `Parametres.defauts`. L'onglet Fond et le profil d'énergie dans les réglages rapides : décris dans ton rapport ce qu'il faut ajouter (le chef de projet branche les onglets et `modules/reglages/`).

## 1. Fond d'écran (`PageFond.qml`)
- Grille des images de `fond.dossier` (défaut `~/Pictures/Wallpapers`, modifiable) en vignettes (`sourceSize` petite, `asynchronous`), fond actuel marqué. Clic = appliquer : `plasma-apply-wallpaperimage <fichier>`, écran de verrouillage (`kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image file://<fichier>`), puis régénérer la palette (`bridge/couleurs.sh <fichier>`) si `couleurs.source` = `fond`. Mémorise le fond dans `fond.actuel`. **Important** : `bridge/couleurs.sh` prend le fond en argument ; vérifie que `ui` (`~/.local/bin/ui`, en lecture seule pour toi) et le script relisent bien `fond.actuel` — sinon décris la modification nécessaire dans ton rapport.
- Bouton « Ajouter un dossier… » non requis ; « Ouvrir le dossier » (`xdg-open`).
- Teste en réappliquant le fond actuel (`outer-wilds.jpg`) seulement : ne change pas le fond de Bastien.

## 2. Météo (`services/Meteo.qml`, `CarteMeteo.qml`)
- Aucune ville par défaut (ne rien inventer, ne pas géolocaliser par IP) : `meteo.ville` vide ⇒ carte masquée et, dans Personnaliser (décris l'emplacement), un champ « Ville ». Avec une ville : géocodage Open-Meteo (`https://geocoding-api.open-meteo.com/v1/search?name=<ville>&count=1&language=fr`) puis prévisions (`https://api.open-meteo.com/v1/forecast?latitude=..&longitude=..&current=temperature_2m,weather_code,wind_speed_10m&daily=temperature_2m_max,temperature_2m_min,weather_code&timezone=auto`) via `Process` + `curl -s` (ou `XMLHttpRequest` si disponible dans Quickshell), rafraîchi toutes les 30 min **seulement** si le tableau a été ouvert récemment, cache dans `~/.local/state/basti-shell/meteo.json`. Carte : icône Material Symbols selon le code météo, température, min/max, 3 jours. Unités `meteo.unites` (`celsius`/`fahrenheit`).
- Teste avec une ville mise temporairement dans les défauts, puis remets `""`.

## 3. Batterie et énergie (`services/Energie.qml`, `modules/alertes/`)
- Alerte batterie (UPower, `Quickshell.Services.UPower`) : notification maison (même style que les bulles, ou bulle via `Notifs`) à `energie.seuilBas` % (défaut 20) et `energie.seuilCritique` % (défaut 8) en décharge, une seule fois par seuil ; option `energie.alertes`.
- Profil d'énergie : `PowerProfiles` (UPower/power-profiles-daemon, présent sur la machine) : exposer le profil courant et `definir(profil)` (économie / équilibré / performance) pour les réglages rapides.

## Vérification spécifique
Captures : onglet Fond, carte météo (ville de test), et alerte batterie déclenchée en abaissant temporairement le seuil au-dessus du niveau réel (puis remis). Ne change pas le profil d'énergie réel pendant les tests (lecture seulement), ni le fond d'écran.
