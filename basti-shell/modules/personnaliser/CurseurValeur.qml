import QtQuick
import qs.services

// Curseur avec valeur affichée. `valeur` entre `min` et `max`, par pas de `pas`.
Item {
    id: racine

    property real valeur: 0
    property real min: 0
    property real max: 1
    property real pas: 1
    property string suffixe: ""
    property int decimales: 0
    signal change(real v)

    width: 260
    height: 32

    readonly property real fraction: max > min ? Math.min(1, Math.max(0, (valeur - min) / (max - min))) : 0

    function depuisX(x) {
        const f = Math.min(1, Math.max(0, (x - 8) / (piste.width - 16)));
        const brut = min + f * (max - min);
        const v = Math.round(brut / pas) * pas;
        change(Math.min(max, Math.max(min, Number(v.toFixed(4)))));
    }

    Rectangle {
        id: piste

        x: 0
        width: parent.width - 56
        height: 8
        radius: 4
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.surfaceContainerHighest

        Rectangle {
            width: 8 + (parent.width - 16) * racine.fraction + 0
            height: parent.height
            radius: 4
            color: Theme.primary

            Behavior on width {
                enabled: !zone.pressed
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
        }

        Rectangle {
            id: poignee

            x: 8 + (parent.width - 16) * racine.fraction - width / 2
            width: zone.pressed ? 6 : 4
            height: zone.pressed ? 28 : 22
            radius: 2
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.primary

            Behavior on x {
                enabled: !zone.pressed
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
            Behavior on height {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }
            Behavior on width {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
        }

        MouseArea {
            id: zone

            anchors.fill: parent
            anchors.topMargin: -12
            anchors.bottomMargin: -12
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => racine.depuisX(mouse.x)
            onPositionChanged: mouse => racine.depuisX(mouse.x)
        }
    }

    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 48
        horizontalAlignment: Text.AlignRight
        textFormat: Text.PlainText
        text: racine.valeur.toFixed(racine.decimales) + racine.suffixe
        color: Theme.texte
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }
}
