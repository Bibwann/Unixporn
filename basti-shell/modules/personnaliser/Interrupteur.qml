import QtQuick
import qs.services

Item {
    id: racine

    property bool valeur: false
    signal bascule(bool v)

    width: 48
    height: 28

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: racine.valeur ? Theme.primary : Theme.surfaceContainerHighest
        border.width: racine.valeur ? 0 : 2
        border.color: Theme.outline

        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    Rectangle {
        id: poignee

        property int taille: racine.valeur ? 20 : (zone.pressed ? 20 : 14)
        width: taille + (Theme.niveauAnim >= 3 && zone.pressed ? 6 : 0)
        height: taille
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        x: racine.valeur ? parent.width - width - 4 : 7
        color: racine.valeur ? Theme.surPrimary : Theme.outline

        Behavior on x {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
        Behavior on taille {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
        Behavior on width {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    MouseArea {
        id: zone

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: racine.bascule(!racine.valeur)
    }
}
