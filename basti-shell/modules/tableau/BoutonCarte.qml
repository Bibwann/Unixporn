import QtQuick
import qs.services

// Petit bouton posé sur un coin d'une carte, montré au survol de celle-ci.
Rectangle {
    id: racine

    property string icone: ""
    property bool enfonce: false
    property bool montre: false
    property int taille: 17      // icône
    signal clique

    width: 30
    height: 30
    radius: 15
    opacity: montre || pointeur.hovered ? 1 : 0
    visible: opacity > 0
    scale: appui.pressed ? 0.88 : pointeur.hovered ? 1.12 : 1
    color: enfonce ? Theme.primary : pointeur.hovered ? Theme.primaryContainer : Theme.surfaceContainerHighest

    Behavior on opacity {
        NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
    }
    Behavior on scale {
        NumberAnimation { duration: Theme.dureeRapide; easing.type: Easing.OutBack }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
    }

    Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: racine.icone
        color: racine.enfonce ? Theme.surPrimary : pointeur.hovered ? Theme.surPrimaryContainer : Theme.texteSecondaire
        font.family: Theme.policeIcones
        font.pixelSize: Theme.px(racine.taille)
    }

    // un HoverHandler, pas une zone à survol : celle-ci retirerait le survol à la carte, et le bouton disparaîtrait
    // sous la souris
    HoverHandler {
        id: pointeur
        margin: 4
        cursorShape: Qt.PointingHandCursor
    }
    MouseArea {
        id: appui
        anchors.fill: parent
        anchors.margins: -4
        onClicked: racine.clique()
    }
}
