import QtQuick
import qs.services

// Case à cocher WinUI 3 : carré de 20 px arrondi, coche noire sur l'accent ; tout le libellé est cliquable.
Item {
    id: c

    property bool coche: false
    property string texte: ""
    signal basculer

    implicitHeight: Math.max(32, libelle.implicitHeight + 12)

    Rectangle {
        id: boite
        width: 20; height: 20
        radius: Theme.rayonPetit
        anchors.verticalCenter: parent.verticalCenter
        color: c.coche ? (zone.containsMouse ? Qt.darker(Theme.accentClair, 1.1) : Theme.accentClair) : zone.containsMouse ? "#0fffffff" : "#08ffffff"
        border.color: c.coche ? "transparent" : "#9effffff"
        Text {
            visible: c.coche
            anchors.centerIn: parent
            text: ""
            font.family: Theme.icones
            font.pixelSize: 12
            color: "#e6000000"
        }
    }
    Text {
        id: libelle
        x: 32
        width: parent.width - x
        anchors.verticalCenter: parent.verticalCenter
        text: c.texte
        wrapMode: Text.Wrap
        color: Theme.texte
        font.family: Theme.police
        font.pixelSize: 14
    }
    MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: c.basculer() }
}
