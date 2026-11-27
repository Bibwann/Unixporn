import QtQuick
import qs.services

Item {
    id: racine

    implicitWidth: Theme.largeurBarre
    implicitHeight: colonne.implicitHeight + 2 * Theme.espaceMoyen

    function decaler(sens) {
        const liste = Kwin.bureaux;
        if (liste.length < 2)
            return;
        const courant = liste.findIndex(b => b.id === Kwin.bureau);
        const suivant = (courant + sens + liste.length) % liste.length;
        Kwin.allerAuBureau(liste[suivant].id);
    }

    Column {
        id: colonne
        anchors.centerIn: parent
        spacing: Theme.espacePetit + 2

        Repeater {
            model: Kwin.bureaux

            Rectangle {
                id: pastille
                required property var modelData
                readonly property bool actif: modelData.id === Kwin.bureau

                anchors.horizontalCenter: parent.horizontalCenter
                width: 10
                height: actif ? 28 : 10
                radius: width / 2
                color: actif ? Theme.primary : (zone.containsMouse ? Theme.outline : Theme.outlineVariant)

                Behavior on height {
                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
                }
                Behavior on color {
                    ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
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
