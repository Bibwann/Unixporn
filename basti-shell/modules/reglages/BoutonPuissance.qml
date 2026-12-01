import QtQuick
import qs.modules.bulles
import qs.services

Item {
    id: racine

    property string icone: ""
    property string etiquette: ""
    property bool confirmation: false
    property bool enAttente: false
    readonly property bool survole: zone.containsMouse

    property string bulle: ""       // type de bulle posé par un clic droit
    signal action

    implicitHeight: 52

    Timer {
        id: delai

        interval: 3000
        onTriggered: racine.enAttente = false
    }

    Rectangle {
        anchors.fill: parent
        radius: racine.enAttente ? Theme.rayonMoyen : height / 2
        color: racine.enAttente ? Theme.errorContainer : (zone.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
        scale: zone.pressed ? 0.94 : 1

        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }

        Text {
            anchors.centerIn: parent
            visible: !racine.enAttente
            textFormat: Text.PlainText
            text: racine.icone
            color: Theme.texte
            font.family: Theme.policeIcones
            font.pixelSize: Theme.px(24)
        }

        Text {
            anchors.centerIn: parent
            visible: racine.enAttente
            text: "Confirmer ?"
            color: Theme.surErrorContainer
            font.family: Theme.policeTexte
            renderType: Text.NativeRendering
            font.pixelSize: Theme.px(11)
            font.weight: Font.Medium
        }

        MouseArea {
            id: zone

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (racine.confirmation && !racine.enAttente) {
                    racine.enAttente = true;
                    delai.restart();
                    return;
                }
                racine.enAttente = false;
                delai.stop();
                racine.action();
            }
        }
    }

    function reinitialiser() {
        enAttente = false;
        delai.stop();
    }

    PastilleBulle { type: racine.bulle }
}
