import QtQuick
import qs.services

// Ligne de réglage : titre, description courte, contrôle à droite (ou dessous si `pleine`).
Item {
    id: racine

    property string titre: ""
    property string description: ""
    property bool pleine: false
    width: parent ? parent.width : 0
    property bool actif: true
    default property alias controle: zone.data

    implicitHeight: pleine ? entete.implicitHeight + zone.implicitHeight + 10 : Math.max(entete.implicitHeight, zone.implicitHeight)
    opacity: actif ? 1 : 0.4

    Behavior on opacity {
        NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
    }

    Column {
        id: entete

        width: racine.pleine ? parent.width : parent.width - zone.implicitWidth - 16
        spacing: 2

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: racine.titre
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.tailleTexte
            font.weight: Font.Medium
            elide: Text.ElideRight
            renderType: Text.NativeRendering
        }
        Text {
            visible: racine.description !== ""
            width: parent.width
            textFormat: Text.PlainText
            text: racine.description
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Theme.tailleTexte - 2
            wrapMode: Text.WordWrap
            renderType: Text.NativeRendering
        }
    }

    Item {
        id: zone

        x: racine.pleine ? 0 : parent.width - width
        y: racine.pleine ? entete.height + 10 : (parent.height - height) / 2
        width: racine.pleine ? parent.width : childrenRect.width
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
        enabled: racine.actif
    }
}
