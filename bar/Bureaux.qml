import QtQuick
import qs.services

Item {
    id: racine

    implicitWidth: colonne.implicitWidth + 2 * Theme.espaceMoyen
    implicitHeight: Theme.hauteurBarre

    function decaler(sens) {
        const liste = Kwin.bureaux;
        if (liste.length < 2)
            return;
        const courant = liste.findIndex(b => b.id === Kwin.bureau);
        const suivant = (courant + sens + liste.length) % liste.length;
        Kwin.allerAuBureau(liste[suivant].id);
    }

    Row {
        id: colonne
        anchors.centerIn: parent
        spacing: Theme.espacePetit + 2

        Repeater {
            model: Kwin.bureaux

            Rectangle {
                id: pastille
                required property var modelData
                readonly property bool actif: modelData.id === Kwin.bureau

                anchors.verticalCenter: parent.verticalCenter
                height: 10
                width: actif ? 28 : 10
                radius: height / 2
                color: actif ? Theme.primary : (zone.containsMouse ? Theme.outline : Theme.outlineVariant)

                Behavior on width {
                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
                }
                Behavior on color {
                    ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                }

                MouseArea {
                    id: zone
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Kwin.allerAuBureau(pastille.modelData.id)
                }
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => racine.decaler(event.angleDelta.y < 0 ? 1 : -1)
    }
}
