pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: racine

    readonly property var repli: ({
        "primary": "#ffb690", "on_primary": "#542202", "primary_container": "#703715",
        "on_primary_container": "#ffdbca", "secondary": "#e6beab", "tertiary": "#cec890",
        "surface": "#1a120e", "surface_container": "#271e19", "surface_container_high": "#322823",
        "surface_container_highest": "#3d332e", "surface_container_low": "#221a15",
        "on_surface": "#f0dfd8", "on_surface_variant": "#d7c2b9", "outline": "#a08d84",
        "outline_variant": "#52443d", "error": "#ffb4ab", "error_container": "#93000a",
        "on_error_container": "#ffdad6", "shadow": "#000000"
    })

    property var lues: ({})

    function couleur(nom) {
        return lues[nom] ?? repli[nom] ?? "#ff00ff";
    }

    // couleur d'accent prise sur l'icône de l'appli active (services/Adaptatif), "transparent" sinon
    property color accentAppli: "transparent"
    readonly property bool suitAppli: Parametres.valeur("couleurs.suivreAppliActive") && accentAppli.a > 0

    function luminance(c) {
        const ch = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }

    readonly property color primary: suitAppli ? accentAppli : couleur("primary")
    readonly property color surPrimary: suitAppli ? (luminance(accentAppli) > 0.32 ? "#161210" : "#ffffff") : couleur("on_primary")
    readonly property color primaryContainer: suitAppli ? Qt.hsla(accentAppli.hslHue, Math.min(accentAppli.hslSaturation, 0.55), 0.24, 1) : couleur("primary_container")
    readonly property color surPrimaryContainer: suitAppli ? Qt.hsla(accentAppli.hslHue, Math.min(accentAppli.hslSaturation, 0.45), 0.90, 1) : couleur("on_primary_container")
    readonly property color secondary: couleur("secondary")
    readonly property color tertiary: couleur("tertiary")
    readonly property color surface: couleur("surface")
    readonly property color surfaceContainer: couleur("surface_container")
    readonly property color surfaceContainerLow: couleur("surface_container_low")
    readonly property color surfaceContainerHigh: couleur("surface_container_high")
    readonly property color surfaceContainerHighest: couleur("surface_container_highest")
    readonly property color texte: couleur("on_surface")
    readonly property color texteSecondaire: couleur("on_surface_variant")
    readonly property color outline: couleur("outline")
    readonly property color outlineVariant: couleur("outline_variant")
    readonly property color error: couleur("error")
    readonly property color errorContainer: couleur("error_container")
    readonly property color surErrorContainer: couleur("on_error_container")

    readonly property string policeTexte: Parametres.valeur("police.texte")
    readonly property int tailleTexte: Parametres.valeur("police.taille")
    readonly property string policeIcones: "Material Symbols Rounded"

    // taille d'un texte ou d'une icône dessinée pour 13 px, ajustée au réglage « police.taille »
    function px(base) {
        return Math.round(base * tailleTexte / 13);
    }

    readonly property int rayonMoyen: Parametres.valeur("bordures.rayon")
    readonly property int rayonPetit: Math.round(rayonMoyen * 0.57)
    readonly property int rayonGrand: Math.round(rayonMoyen * 1.57)
    readonly property int epaisseurBordure: Parametres.valeur("bordures.epaisseur")
    readonly property color couleurBordure: {
        const c = Parametres.valeur("bordures.couleur");
        return c === "primary" ? primary : c === "aucune" ? "transparent" : outlineVariant;
    }

    readonly property real densite: Parametres.valeur("apparence.densite")
    readonly property int espacePetit: Math.round(4 * densite)
    readonly property int espaceMoyen: Math.round(8 * densite)
    readonly property int espaceGrand: Math.round(16 * densite)

    readonly property int hauteurBarre: Parametres.valeur("barre.hauteur")

    readonly property bool barreEnBas: Parametres.valeur("barre.position") === "bas"

    // 0 aucune, 1 sobre, 2 expressif, 3 maximum : les composants activent leurs effets selon ce niveau
    readonly property int niveauAnim: ["aucune", "sobre", "expressif", "maximum"].indexOf(Parametres.valeur("animations.niveau"))
    readonly property real facteurDuree: niveauAnim <= 0 ? 0 : Parametres.valeur("animations.vitesse") * (niveauAnim === 3 ? 1.15 : 1)

    readonly property int dureeRapide: 150 * facteurDuree
    readonly property int dureeNormale: 280 * facteurDuree
    readonly property int dureeLente: 450 * facteurDuree

    // courbe des mouvements : douce en sobre, avec léger dépassement en expressif, franc en maximum
    // animations.courbe impose sa forme ; "auto" la laisse au niveau
    readonly property string choixCourbe: Parametres.valeur("animations.courbe")
    readonly property bool courbeImposee: choixCourbe !== "auto"
    readonly property int courbe: courbeImposee
        ? ({ "douce": Easing.InOutSine, "ressort": Easing.OutBack, "rebond": Easing.OutBounce, "nette": Easing.OutExpo })[choixCourbe]
        : niveauAnim >= 2 ? Easing.OutBack : Easing.OutCubic
    readonly property real rebond: courbeImposee ? (choixCourbe === "ressort" ? 1.6 : 0)
        : niveauAnim === 3 ? 1.8 : niveauAnim === 2 ? 1.1 : 0

    // style d'ouverture des panneaux : glisse | deplie | morphing | fondu | zoom
    readonly property string animPanneaux: {
        const choix = Parametres.valeur("animations.panneaux");
        return choix !== "auto" ? choix : niveauAnim >= 3 ? "morphing" : niveauAnim === 2 ? "deplie" : "glisse";
    }
    readonly property string animNotifications: Parametres.valeur("animations.notifications")
    readonly property int courbeDouce: Easing.OutCubic
    readonly property bool bullesSavon: Parametres.valeur("animations.bulles") === true && niveauAnim > 0
        && PowerProfiles.profile !== PowerProfile.PowerSaver
    readonly property bool bullesSouples: Parametres.valeur("animations.bullesSouples") === true && niveauAnim > 0
        && PowerProfiles.profile !== PowerProfile.PowerSaver
    readonly property var courbeEmphase: ({
        "type": Easing.BezierSpline,
        "bezierCurve": [0.2, 0, 0, 1, 1, 1]
    })

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/basti-shell/couleurs.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                racine.lues = JSON.parse(text());
            } catch (e) {
                console.warn("couleurs.json illisible :", e);
            }
        }
    }
}
