import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services

// Languette d'angle compacte et intégrée au bord de l'écran (raccords concaves).
// Taille de fenêtre fixe + masque d'entrée Wayland (mask) : aucun redimensionnement Wayland au survol,
// les clics hors languette passent au travers, et le pixel extrême du coin répond instantanément.
PanelWindow {
    id: racine

    property string choix: "bas-droite"      // aucun | bas-gauche | bas-droite
    property string icone: ""
    property string texte: ""
    signal clique
    readonly property bool droite: choix === "bas-droite"
    readonly property bool survole: zone.containsMouse || zone.pressed

    readonly property real r: 7
    readonly property int duree: Theme.niveauAnim === 0 ? 0 : 95
    property real largeur: survole ? 78 : 34
    property real hauteur: survole ? 22 : 8

    Behavior on largeur {
        NumberAnimation { duration: racine.duree; easing.type: Easing.OutCubic }
    }
    Behavior on hauteur {
        NumberAnimation { duration: racine.duree; easing.type: Easing.OutCubic }
    }

    // la fenêtre au premier plan seulement : un plein écran oublié en arrière-plan ne doit pas cacher la languette
    readonly property bool pleinEcranActif: Kwin.fenetresDuBureau.some(f => f.active && !f.reduite && f.pleinEcran && (!racine.screen || f.ecran === "" || f.ecran === racine.screen.name))

    visible: choix !== "aucun" && !pleinEcranActif
    anchors {
        bottom: true
        left: !droite
        right: droite
    }
    // barre en bas : la languette se pose sur son bord intérieur
    readonly property bool barreFlottante: Parametres.valeur("barre.forme") === "flottante"
    margins {
        bottom: Theme.barreEnBas ? Theme.hauteurBarre + (barreFlottante ? Theme.espaceMoyen : 0) : 0
        left: Theme.barreEnBas && barreFlottante && !droite ? Theme.espaceMoyen + Theme.rayonGrand : 0
        right: Theme.barreEnBas && barreFlottante && droite ? Theme.espaceMoyen + Theme.rayonGrand : 0
    }
    implicitWidth: 86
    implicitHeight: 30
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "dock"

    // masque discret (sans réécrire la région Wayland à chaque frame d'animation)
    mask: Region {
        x: racine.droite ? (racine.implicitWidth - (racine.survole ? 78 : 36)) : 0
        y: racine.implicitHeight - (racine.survole ? 22 : 12)
        width: racine.survole ? 78 : 36
        height: racine.survole ? 22 : 12
    }

    Item {
        anchors.fill: parent

        Rectangle {
            id: corps
            anchors.bottom: parent.bottom
            anchors.right: racine.droite ? parent.right : undefined
            anchors.left: racine.droite ? undefined : parent.left
            width: Math.ceil(racine.largeur)
            height: Math.ceil(racine.hauteur)
            topLeftRadius: racine.droite ? Math.min(racine.r, height) : 0
            topRightRadius: racine.droite ? 0 : Math.min(racine.r, height)
            color: zone.pressed ? Theme.primaryContainer : Theme.surface

            Behavior on color {
                ColorAnimation { duration: racine.duree; easing.type: Easing.OutCubic }
            }

            // petit point d'accent côté intérieur (dégagé de l'arrondi physique du coin de l'écran)
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: racine.droite ? parent.left : undefined
                anchors.leftMargin: racine.droite ? 8 : 0
                anchors.right: racine.droite ? undefined : parent.right
                anchors.rightMargin: racine.droite ? 0 : 8
                width: 4
                height: 4
                radius: 2
                color: Theme.primary
                opacity: racine.survole ? 0 : 0.9

                Behavior on opacity {
                    NumberAnimation { duration: racine.duree; easing.type: Easing.OutCubic }
                }
            }

            Row {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: racine.droite ? -3 : 3
                spacing: 4
                opacity: racine.hauteur > 14 ? Math.min(1, (racine.hauteur - 14) / 6) : 0
                visible: opacity > 0.01

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: racine.icone
                    color: zone.pressed ? Theme.surPrimaryContainer : Theme.primary
                    font.family: Theme.policeIcones
                    font.pixelSize: Theme.px(13)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: racine.texte
                    color: zone.pressed ? Theme.surPrimaryContainer : Theme.texte
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(11)
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }
            }
        }

        // raccord concave horizontal (bord bas)
        Shape {
            id: raccordH
            readonly property real rc: Math.min(racine.r, corps.height)
            x: racine.droite ? (corps.x - rc) : (corps.x + corps.width)
            y: parent ? (parent.height - rc) : 0
            width: rc
            height: rc
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: corps.color
                startX: racine.droite ? raccordH.rc : 0
                startY: 0
                PathArc {
                    x: racine.droite ? 0 : raccordH.rc
                    y: raccordH.rc
                    radiusX: raccordH.rc
                    radiusY: raccordH.rc
                    direction: racine.droite ? PathArc.Clockwise : PathArc.Counterclockwise
                }
                PathLine { x: racine.droite ? raccordH.rc : 0; y: raccordH.rc }
                PathLine { x: racine.droite ? raccordH.rc : 0; y: 0 }
            }
        }

        // raccord concave vertical (bord latéral)
        Shape {
            id: raccordV
            visible: !(Theme.barreEnBas && racine.barreFlottante)
            readonly property real rc: Math.min(racine.r, corps.width)
            x: racine.droite ? (parent ? parent.width - rc : 0) : 0
            y: corps.y - rc
            width: rc
            height: rc
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: corps.color
                startX: racine.droite ? raccordV.rc : 0
                startY: 0
                PathArc {
                    x: racine.droite ? 0 : raccordV.rc
                    y: raccordV.rc
                    radiusX: raccordV.rc
                    radiusY: raccordV.rc
                    direction: racine.droite ? PathArc.Clockwise : PathArc.Counterclockwise
                }
                PathLine { x: racine.droite ? raccordV.rc : 0; y: raccordV.rc }
                PathLine { x: racine.droite ? raccordV.rc : 0; y: 0 }
            }
        }

        // ancré au pixel extrême du coin (largeur/hauteur mini 12 px en hauteur pour capter instantanément le coin)
        MouseArea {
            id: zone
            anchors.bottom: parent.bottom
            anchors.right: racine.droite ? parent.right : undefined
            anchors.left: racine.droite ? undefined : parent.left
            width: Math.max(36, Math.ceil(racine.largeur))
            height: Math.max(12, Math.ceil(racine.hauteur))
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: racine.clique()
        }
    }
}
