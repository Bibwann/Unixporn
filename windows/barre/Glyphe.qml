import QtQuick
import Quickshell
import qs.services

// Icône système : glyphe Segoe Fluent Icons si la police est installée, sinon icône symbolique du thème.
Item {
    id: g

    property string code: ""        // point de code Segoe Fluent Icons, ex. ""
    property string repli: ""       // nom d'icône freedesktop
    property real taille: 16
    property color couleur: Theme.texte

    implicitWidth: taille
    implicitHeight: taille

    Text {
        visible: Theme.icones !== ""
        anchors.centerIn: parent
        text: g.code
        font.family: Theme.icones
        font.pixelSize: g.taille
        color: g.couleur
    }
    Image {
        visible: Theme.icones === ""
        anchors.fill: parent
        source: g.repli ? Quickshell.iconPath(g.repli + "-symbolic", true) || Quickshell.iconPath(g.repli, true) : ""
        sourceSize: Qt.size(g.taille * 2, g.taille * 2)
    }
}
