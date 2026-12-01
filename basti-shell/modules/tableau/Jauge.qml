import QtQuick
import QtQuick.Shapes
import qs.modules.bulles
import qs.services

// Jauge circulaire vectorielle GPU (Shape.CurveRenderer au lieu de Canvas 2D logiciel).
Item {
    id: racine

    property string bulle: ""       // type de bulle que cet élément peut devenir

    property real valeur: 0
    property string texte: ""
    property string icone: ""
    property string etiquette: ""
    property color couleur: Theme.primary
    property real affichee: valeur
    property real entree: 1
    readonly property real fraction: Math.max(0, Math.min(1, affichee * entree))

    implicitHeight: 96 + etiquetteTexte.implicitHeight + Theme.espaceMoyen

    Behavior on affichee {
        NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbe }
    }

    Shape {
        id: arc
        anchors.horizontalCenter: parent.horizontalCenter
        width: 96
        height: 96
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.surfaceContainerHighest
            strokeWidth: 8
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: 48
                centerY: 48
                radiusX: 44
                radiusY: 44
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: racine.fraction > 0.005 ? racine.couleur : "transparent"
            strokeWidth: 8
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: 48
                centerY: 48
                radiusX: 44
                radiusY: 44
                startAngle: -90
                sweepAngle: racine.fraction * 360
            }
        }
    }

    Column {
        anchors.centerIn: arc

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: racine.icone
            color: racine.couleur
            font.family: Theme.policeIcones
            font.pixelSize: Theme.px(20)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: racine.texte
            color: Theme.texte
            font.family: Theme.policeTexte
            renderType: Text.NativeRendering
            font.weight: Font.Medium
            font.pixelSize: Theme.px(14)
        }
    }

    Text {
        id: etiquetteTexte
        anchors.top: arc.bottom
        anchors.topMargin: Theme.espaceMoyen
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        text: racine.etiquette
        color: Theme.texteSecondaire
        font.family: Theme.policeTexte
        renderType: Text.NativeRendering
        font.pixelSize: Theme.px(12)
    }

    PastilleBulle { type: racine.bulle }
}
