import QtQuick
import qs.services

Rectangle {
    id: racine

    property string texte: ""
    property bool accent: false
    signal clique

    width: libelle.implicitWidth + 32
    height: 36
    radius: height / 2
    color: accent ? (zone.containsMouse ? Qt.lighter(Theme.primary, 1.1) : Theme.primary) : (zone.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
    scale: zone.pressed ? 0.94 : 1

    Behavior on color {
        ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
    }
    Behavior on scale {
        NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
    }

    Text {
        id: libelle

        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: racine.texte
        color: racine.accent ? Theme.surPrimary : Theme.texte
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    MouseArea {
        id: zone

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: racine.clique()
    }
}
