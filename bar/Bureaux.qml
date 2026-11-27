import QtQuick
import qs.services

Item {
    id: racine

    readonly property int pas: 20
    readonly property int indexActif: Math.max(0, Kwin.bureaux.findIndex(b => b.id === Kwin.bureau))
    readonly property real origine: (width - Kwin.bureaux.length * pas) / 2

    property int precedent: 0
    property real bordGauche: 0
    property real bordDroit: 0

    implicitWidth: Kwin.bureaux.length * pas + 2 * Theme.espaceMoyen
    implicitHeight: Theme.hauteurBarre

    function decaler(sens) {
        const liste = Kwin.bureaux;
        if (liste.length < 2)
            return;
        const suivant = (indexActif + sens + liste.length) % liste.length;
        Kwin.allerAuBureau(liste[suivant].id);
    }

    // un seul indicateur : son bord avant part vite, son bord arrière suit (il s'étire pendant le trajet)
    property bool versDroite: true
    function placer() {
        versDroite = indexActif >= precedent;
        precedent = indexActif;
        bordGauche = origine + indexActif * pas;
        bordDroit = bordGauche + pas;
    }
    onIndexActifChanged: placer()
    onOrigineChanged: placer()
    Component.onCompleted: placer()

    readonly property int dureeAvant: Theme.niveauAnim >= 3 ? Theme.dureeRapide : Theme.dureeNormale
    readonly property int dureeArriere: Theme.niveauAnim >= 3 ? Theme.dureeNormale * 1.4 : Theme.dureeNormale

    Behavior on bordGauche {
        NumberAnimation {
            duration: racine.versDroite ? racine.dureeArriere : racine.dureeAvant
            easing.type: Theme.courbeDouce
        }
    }
    Behavior on bordDroit {
        NumberAnimation {
            duration: racine.versDroite ? racine.dureeAvant : racine.dureeArriere
            easing.type: Theme.courbeDouce
        }
    }

    Repeater {
        model: Kwin.bureaux

        Rectangle {
            id: pastille
            required property var modelData
            required property int index

            x: racine.origine + index * racine.pas + (racine.pas - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: zone.containsMouse ? Theme.outline : Theme.outlineVariant

            Behavior on color {
                ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
            Behavior on x {
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }

            MouseArea {
                id: zone
                anchors.centerIn: parent
                width: racine.pas
                height: racine.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Kwin.allerAuBureau(pastille.modelData.id)
            }
        }
    }

    Rectangle {
        x: racine.bordGauche + 1
        width: Math.max(8, racine.bordDroit - racine.bordGauche - 2)
        height: 8
        radius: 4
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.primary
        visible: Kwin.bureaux.length > 0

        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => racine.decaler(event.angleDelta.y < 0 ? 1 : -1)
    }
}
