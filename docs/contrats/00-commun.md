# Règles communes aux contrats 4 à 7 (lot « fluidité et personnalisation »)

## Contexte
basti-shell : shell Quickshell 0.3.2 (git) écrit de zéro, par-dessus KWin (Plasma 6.8, Wayland). Il tourne comme service (c'est le shell réel de Bastien, il le voit en direct) et se recharge tout seul à chaque enregistrement de fichier. Barre pleine largeur collée **en haut**, panneaux qui descendent dessous. Lis `docs/contrats/1-barre.md` puis le code (`shell.qml`, `services/`, `bar/`, `modules/`).

Demande de Bastien : « améliore la sensation et la fluidité, de l'animation de fou, un moyen de personnaliser ce thème avec des sous-options (couleur, bordures, animations…), et qu'il s'adapte à la fenêtre actuelle avec une option ». Il juge au ressenti : tout doit être fluide (pas de saut, pas de saccade, pas de clignotement), cohérent, soigné.

## Socle (ne pas modifier sauf mention dans ton contrat)
- `services/Parametres.qml` (singleton) : réglages lus/écrits à chaud dans `~/.config/basti-shell/reglages.json`. `Parametres.valeur("barre.hauteur")`, `Parametres.ecrire(cle, v)`, `Parametres.reinitialiser()`. Toutes les clés et valeurs par défaut sont dans `defauts` : **lis le fichier**. N'invente pas de clé : s'il t'en manque une, ajoute-la dans `defauts` avec un commentaire (seule modification permise de ce fichier) et signale-la dans ton rapport.
- `services/Theme.qml` : couleurs Material (`primary`, `surPrimary`, `primaryContainer`, `surPrimaryContainer`, `secondary`, `tertiary`, `surface`, `surfaceContainer*`, `texte`, `texteSecondaire`, `outline`, `outlineVariant`, `error`…), `rayonPetit/Moyen/Grand`, `epaisseurBordure`, `couleurBordure`, `hauteurBarre`, `policeTexte`, `tailleTexte`, `policeIcones`, `espacePetit/Moyen/Grand`.
  - Animations : `niveauAnim` (0 aucune, 1 sobre, 2 expressif, 3 maximum), `dureeRapide/Normale/Lente` (0 si aucune), `courbe` (OutBack en expressif/maximum, OutCubic sinon) avec `rebond` à mettre dans `easing.overshoot`, `courbeDouce` (OutCubic : couleurs, opacités), `courbeEmphase` (BezierSpline).
  - `accentAppli` (couleur, `"transparent"` par défaut) : quand `couleurs.suivreAppliActive` est vrai, `primary` la prend.
- `services/Kwin.qml` : `bureau`, `bureaux`, `fenetres` (chaque fenêtre : `id, titre, classe, appli, reduite, active, bureaux, x, y, largeur, hauteur, pleinEcran, ecran`), `fenetreActive`, `fenetresDuBureau`, `activer/reduire/fermer/allerAuBureau/montrerBureau`.
- `services/Etat.qml` : `panneau` ("", "lanceur", "tableau", "reglages"), `basculer(nom)`, `fermer()`, `personnaliser` (bool : fenêtre Personnaliser ouverte), `ouvrirPersonnaliser()`.

## Pièges connus (obligatoires)
- Tout `Text`/`TextInput` en Rubik : `renderType: Text.NativeRendering`, sinon invisible.
- Pas de propriété nommée `onXxx` (prise pour un gestionnaire de signal).
- Couleurs et opacités : `Theme.courbeDouce` (jamais OutBack sur une couleur). Mouvements/tailles : `Theme.courbe` + `easing.overshoot: Theme.rebond`.
- Toute animation respecte `Theme.niveauAnim` : 0 = instantané, 1 = glissements/fondus doux, 2 = ressorts légers, 3 = maximum (étirements, décalages en cascade, morphing, micro-rebonds, effets au survol). Les effets « en plus » du niveau 3 sont conditionnés par `Theme.niveauAnim >= 3`.
- Une fenêtre (`PanelWindow`, `PopupWindow`) transparente plus grande que son contenu est floutée par l'effet de flou de KWin → bande floue visible. Une fenêtre ne doit jamais être plus grande que ce qu'elle dessine, sauf pendant qu'un panneau est ouvert (capteur de clics plein écran), et elle doit être `visible: false` sinon.
- Le flou d'arrière-plan s'obtient avec `BackgroundEffect.blurRegion` (`import Quickshell.Wayland`, voir `ref/Quickshell/Wayland/_BackgroundEffect/`), pas autrement.
- `PanelWindow` : `WlrLayershell.layer`, `.namespace`, `.keyboardFocus` ; vérifie chaque nom dans `ref/Quickshell/**/*.qmltypes`. Rien d'autre n'existe.

## Interdits
Aucune commande git, aucune installation, pas de sudo. Ne lis pas `~/.local/opt/caelestia` ni `~/.local/share/ui-caelestia`. Ne touche qu'aux fichiers de ton contrat. Quatre agents travaillent en même temps : n'édite jamais les fichiers d'un autre ; `shell.qml` seulement par insertion minimale (Edit sur une ligne, relu juste avant). Ne déclenche aucune action d'alimentation. Ne tue que les processus `qs` que tu as lancés toi-même.

## Vérification
- **Interdit absolu : `systemctl --user restart/stop basti-shell`.** Arrêter le service retire le serveur de notifications au bureau de Bastien et fait planter son navigateur. Quickshell recharge la config tout seul à chaque enregistrement de fichier ; lis les erreurs avec `journalctl --user -u basti-shell --since -20s -o cat | grep -E "WARN|ERROR" | grep -v desktopentry`. Pour un essai isolé : config de test dans `/tmp/claude-1000/` sans NotificationServer ni SystemTray.
- Instance de test isolée : `qs -p "$HOME/.config/quickshell/basti-shell"` lance une **deuxième** instance par-dessus le shell réel (doublons visibles, normal) ; après enregistrement, `journalctl --user -u basti-shell --since -20s -o cat | grep -E "WARN|ERROR" | grep -v desktopentry` : aucune ligne venant de tes fichiers. Les autres agents relancent aussi le service : en cas d'erreur dans un fichier qui n'est pas à toi, attends 1 min et relance.
- IPC : `qs ipc --pid $(systemctl --user show -p MainPID --value basti-shell) call panneaux basculer tableau` (ou `personnaliser`).
- Changer un réglage pour tester : éditer `~/.config/basti-shell/reglages.json` (rechargé à chaud) ; **remets-le comme tu l'as trouvé** à la fin.
- Captures : `spectacle -b -n -f -o /tmp/claude-1000/<nom>.png` puis lis l'image ; pour une animation, plusieurs captures espacées de 80 ms.

## Rapport
Fichiers créés/modifiés (rôle en une ligne), clés ajoutées à `Parametres.defauts`, dernière sortie de vérification, ce que montrent les captures, ce qui n'a pas été testé, incertitudes.
