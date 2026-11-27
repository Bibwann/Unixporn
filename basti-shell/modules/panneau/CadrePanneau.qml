import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services

// Fenêtre plein écran (capteur de clics) qui n'existe que pendant l'ouverture, la vie et la fermeture du panneau.
// Le panneau naît de la barre : barre + panneau forment une seule forme grâce aux coins inversés.
PanelWindow {
    id: racine

    required property string nom
    property int largeurPanneau: 420
    property int hauteurPanneau: 0
    property string alignement: "gauche"
    // bouton de la barre d'où naît le panneau (centre horizontal et largeur), en coordonnées de la fenêtre
    property real centreBouton: alignement === "droite" ? fond.width - 25 : alignement === "centre" ? fond.width / 2 : 25
    property real largeurBouton: 34
    default property alias contenu: zone.data

    readonly property bool ouvert: Etat.panneau === nom
    // 0 -> 1 : largeur (niveau 3), hauteur ou glissement, contenu
    property real pLarg: 0
    property real pHaut: 0
    property real pContenu: 0

    // délai avant l'arrivée du contenu (ms), lu par les cartes et lignes pour caler leur cascade
    readonly property real delaiContenu: Theme.niveauAnim >= 3 ? 0.5 * Theme.dureeLente
        : Theme.niveauAnim === 2 ? 0.3 * Theme.dureeLente : 0

    readonly property real hauteurMax: fond.height
    property real hauteurFinale: Math.min(hauteurPanneau > 0 ? hauteurPanneau : hauteurMax, hauteurMax)
    readonly property real largeurFinale: Math.min(largeurPanneau, fond.width)
    readonly property real xFinal: alignement === "droite" ? fond.width - largeurFinale
        : alignement === "centre" ? (fond.width - largeurFinale) / 2 : 0

    signal ouverture

    Behavior on hauteurFinale {
        enabled: racine.pHaut > 0.99
        NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
    }

    ParallelAnimation {
        id: animOuverture

        NumberAnimation {
            target: racine; property: "pLarg"; to: 1
            duration: Theme.niveauAnim >= 3 ? 0.55 * Theme.dureeLente : 0
            easing.type: Easing.OutCubic
        }
        SequentialAnimation {
            PauseAnimation { duration: Theme.niveauAnim >= 3 ? 0.18 * Theme.dureeLente : 0 }
            NumberAnimation {
                target: racine; property: "pHaut"; to: 1
                duration: Theme.niveauAnim === 1 ? Theme.dureeNormale * 1.2 : Theme.dureeLente
                easing.type: Theme.courbe
                easing.overshoot: Theme.rebond
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: racine.delaiContenu }
            NumberAnimation {
                target: racine; property: "pContenu"; to: 1
                duration: Theme.dureeNormale
                easing.type: Theme.courbeDouce
            }
        }
    }

    // fermeture : ~70 % de la durée d'ouverture, sans dépassement
    ParallelAnimation {
        id: animFermeture

        NumberAnimation {
            target: racine; property: "pContenu"; to: 0
            duration: 0.7 * Theme.dureeRapide
            easing.type: Theme.courbeDouce
        }
        SequentialAnimation {
            PauseAnimation { duration: Theme.niveauAnim >= 3 ? 0.25 * 0.7 * Theme.dureeLente : 0 }
            NumberAnimation {
                target: racine; property: "pLarg"; to: 0
                duration: Theme.niveauAnim >= 3 ? 0.45 * 0.7 * Theme.dureeLente : 0
                easing.type: Easing.InOutCubic
            }
        }
        NumberAnimation {
            target: racine; property: "pHaut"; to: 0
            duration: 0.7 * Theme.dureeLente
            easing.type: Easing.InOutCubic
        }
    }

    BackgroundEffect.blurRegion: voile.flou ? regionVoile : regionVide

    Region {
        id: regionVoile
        item: voile
    }
    Region {
        id: regionVide
        width: 0
        height: 0
    }

    visible: ouvert || pHaut > 0.001
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "basti-shell-" + nom
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    margins.top: Theme.hauteurBarre

    Component.onCompleted: {
        if (ouvert) {
            ouverture();
            animOuverture.restart();
            fond.forceActiveFocus();
        }
    }

    onOuvertChanged: {
        if (ouvert) {
            animFermeture.stop();
            ouverture();
            animOuverture.restart();
            fond.forceActiveFocus();
        } else {
            animOuverture.stop();
            animFermeture.restart();
        }
    }

    FocusScope {
        id: fond
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: Etat.fermer()

        MouseArea {
            anchors.fill: parent
            onClicked: Etat.fermer()
        }

        Voile {
            id: voile
            progression: racine.pHaut
        }

        Item {
            id: panneau

            readonly property bool morphing: Theme.niveauAnim >= 3
            readonly property real pL: morphing ? racine.pLarg : 1
            readonly property real largeurEnCours: racine.largeurBouton + (racine.largeurFinale - racine.largeurBouton) * pL

            x: morphing ? (racine.centreBouton - racine.largeurBouton / 2) * (1 - pL) + racine.xFinal * pL : racine.xFinal
            y: Theme.niveauAnim === 1 ? -racine.hauteurFinale * (1 - racine.pHaut) : 0
            width: morphing ? largeurEnCours : racine.largeurFinale
            height: Theme.niveauAnim === 1 || Theme.niveauAnim === 0
                ? racine.hauteurFinale : Math.max(0, racine.hauteurFinale * racine.pHaut)
            opacity: Theme.niveauAnim === 1 ? Math.min(1, racine.pHaut) : 1

            readonly property real rayon: Theme.rayonGrand
            readonly property real rayonGauche: Math.min(rayon, x, height)
            readonly property real rayonDroit: Math.min(rayon, fond.width - x - width, height)

            // le panneau déborde au-dessus de la fenêtre (coins du haut cachés) : il se fond dans la barre
            Rectangle {
                y: -panneau.rayon - 2 * Theme.epaisseurBordure
                width: parent.width
                height: parent.height + panneau.rayon + 2 * Theme.epaisseurBordure
                radius: panneau.rayon
                topLeftRadius: panneau.rayon
                topRightRadius: panneau.rayon
                bottomLeftRadius: panneau.rayonGauche
                bottomRightRadius: panneau.rayonDroit
                color: Theme.surface
                border.width: Theme.epaisseurBordure
                border.color: Theme.couleurBordure
            }

            MouseArea {
                anchors.fill: parent
            }

            Item {
                anchors.fill: parent
                clip: true

                Item {
                    id: zone
                    x: racine.xFinal - panneau.x
                    width: racine.largeurFinale
                    height: racine.hauteurFinale
                    opacity: racine.pContenu
                }
            }

            // coin inversé côté droit (concave) : raccord panneau / barre
            Shape {
                x: panneau.width
                y: 0
                width: panneau.rayonDroit
                height: panneau.rayonDroit
                visible: panneau.rayonDroit > 0.5
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: Theme.surface
                    strokeWidth: -1
                    startX: 0
                    startY: 0
                    PathLine { x: panneau.rayonDroit; y: 0 }
                    PathArc {
                        x: 0
                        y: panneau.rayonDroit
                        radiusX: panneau.rayonDroit
                        radiusY: panneau.rayonDroit
                        direction: PathArc.Counterclockwise
                    }
                    PathLine { x: 0; y: 0 }
                }
            }

            // coin inversé côté gauche
            Shape {
                x: -panneau.rayonGauche
                y: 0
                width: panneau.rayonGauche
                height: panneau.rayonGauche
                visible: panneau.rayonGauche > 0.5
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: Theme.surface
                    strokeWidth: -1
                    startX: panneau.rayonGauche
                    startY: 0
                    PathLine { x: 0; y: 0 }
                    PathArc {
                        x: panneau.rayonGauche
                        y: panneau.rayonGauche
                        radiusX: panneau.rayonGauche
                        radiusY: panneau.rayonGauche
                        direction: PathArc.Clockwise
                    }
                    PathLine { x: panneau.rayonGauche; y: 0 }
                }
            }
        }
    }
}
