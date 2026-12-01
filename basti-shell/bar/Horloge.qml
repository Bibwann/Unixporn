import QtQuick
import Quickshell
import qs.services

Item {
    id: racine

    property bool actif: false
    readonly property bool secondes: Parametres.valeur("barre.secondes")

    implicitWidth: ligne.implicitWidth + 2 * Theme.espaceGrand
    implicitHeight: Theme.hauteurBarre

    signal clique
    signal cliqueDroit

    SystemClock {
        id: horloge
        precision: racine.secondes ? SystemClock.Seconds : SystemClock.Minutes
    }

    readonly property bool h24: Parametres.valeur("barre.format24h")
    readonly property string modeDate: Parametres.valeur("barre.date")
    readonly property string heure: Qt.formatDateTime(horloge.date, (h24 ? "HH:mm" : "h:mm") + (racine.secondes ? ":ss" : "") + (h24 ? "" : " AP"))

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: 32
        radius: (zone.containsMouse || racine.actif) ? Theme.rayonMoyen : Theme.rayonPetit
        color: racine.actif ? Theme.primaryContainer : (zone.containsMouse ? Theme.surfaceContainerHigh : "transparent")
        clip: true

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }

        Ondulation { id: onde }
    }

    Row {
        id: ligne
        anchors.centerIn: parent
        spacing: 0

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: racine.modeDate !== "aucune"
            textFormat: Text.PlainText
            text: racine.modeDate === "aucune" ? "" : Qt.locale("fr_FR").toString(horloge.date, racine.modeDate === "longue" ? "dddd d MMMM" : "ddd d MMM") + "   "
            color: racine.actif ? Theme.surPrimaryContainer : Theme.texte
            font.family: Theme.policeTexte
            font.weight: Font.Medium
            renderType: Text.NativeRendering
            font.pixelSize: Theme.px(14)

            Behavior on color {
                ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
        }

        Repeater {
            model: racine.heure.length

            RouleauChiffre {
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                texte: racine.heure.charAt(index)
                couleur: racine.actif ? Theme.surPrimaryContainer : Theme.texte
            }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => onde.declencher(mouse.x, mouse.y)
        onClicked: mouse => mouse.button === Qt.RightButton ? racine.cliqueDroit() : racine.clique()
    }
}
