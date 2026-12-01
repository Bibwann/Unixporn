import QtQuick
import qs.services

Item {
    id: racine

    property string icone: ""
    property color couleurIcone: Theme.texteSecondaire
    property int tailleIcone: 24
    property bool actif: false          // panneau ouvert par ce bouton
    // de combien la zone cliquable dépasse le dessin, pour atteindre le bord de l'écran
    property real debordGauche: 0
    property real debordVertical: 0
    readonly property alias survol: zone.containsMouse

    signal clique

    implicitWidth: 40
    implicitHeight: 40

    Rectangle {
        anchors.fill: parent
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

    Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: racine.icone
        color: racine.actif ? Theme.surPrimaryContainer : racine.couleurIcone
        font.family: Theme.policeIcones
        font.pixelSize: racine.tailleIcone
        scale: zone.pressed ? 0.88 : (zone.containsMouse && Theme.niveauAnim >= 3 ? 1.12 : 1)

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        anchors.leftMargin: -racine.debordGauche
        anchors.topMargin: -racine.debordVertical
        anchors.bottomMargin: -racine.debordVertical
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => onde.declencher(mouse.x - racine.debordGauche, mouse.y - racine.debordVertical)
        onClicked: racine.clique()
    }
}
