import QtQuick
import qs.services

// Tuile des paramètres rapides de Windows 11 : bouton 96×48 (accent plein quand actif), nom dessous.
// Avec `chevron`, la tuile est coupée en deux : la partie gauche bascule, la droite ouvre la page détaillée.
Item {
    id: t

    property string glyphe: ""
    property string nom: ""
    property bool actif: false
    property bool chevron: false

    signal basculer
    signal detailler

    width: 96
    height: 48 + 6 + etiquette.height

    readonly property color encre: actif ? "#e6000000" : Theme.texte

    function fond(zone) {
        if (t.actif)
            return zone.pressed ? Qt.darker(Theme.accentClair, 1.25) : zone.containsMouse ? Qt.darker(Theme.accentClair, 1.1) : Theme.accentClair;
        return zone.pressed ? "#08ffffff" : zone.containsMouse ? "#15ffffff" : "#0fffffff";
    }

    Rectangle {
        id: bouton
        width: parent.width
        height: 48
        radius: Theme.rayonPetit
        color: t.fond(zoneG)
        border.color: t.actif ? "transparent" : "#12ffffff"
        clip: true

        // moitié droite d'une tuile coupée : son propre fond au survol
        Rectangle {
            visible: t.chevron
            x: parent.width - 32
            width: 32
            height: parent.height
            radius: Theme.rayonPetit
            color: t.fond(zoneD)
            Rectangle { x: 0; width: Theme.rayonPetit; height: parent.height; color: parent.color }
        }
        Rectangle {
            visible: t.chevron
            x: parent.width - 32
            width: 1
            height: parent.height
            color: t.actif ? "#33000000" : "#12ffffff"
        }

        Text {
            x: t.chevron ? (parent.width - 32 - width) / 2 : (parent.width - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: t.glyphe
            font.family: Theme.icones
            font.pixelSize: 16
            color: t.encre
            scale: zoneG.pressed ? 0.88 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }
        }
        Text {
            visible: t.chevron
            x: parent.width - 16 - width / 2
            anchors.verticalCenter: parent.verticalCenter
            text: ""
            font.family: Theme.icones
            font.pixelSize: 12
            color: t.encre
        }

        MouseArea {
            id: zoneG
            width: t.chevron ? parent.width - 32 : parent.width
            height: parent.height
            hoverEnabled: true
            onClicked: t.basculer()
        }
        MouseArea {
            id: zoneD
            visible: t.chevron
            x: parent.width - 32
            width: 32
            height: parent.height
            hoverEnabled: true
            onClicked: t.detailler()
        }
    }

    Text {
        id: etiquette
        y: 48 + 6
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: t.nom
        elide: Text.ElideRight
        color: Theme.texte
        font.family: Theme.police
        font.pixelSize: 12
    }
}
