import QtQuick
import qs.services

// Une ligne chiffrée : nom à gauche, valeur à droite, barre fine dessous.
Column {
    id: racine

    property string nom: ""
    property string valeur: ""
    property real part: 0
    property color couleur: Theme.primary

    spacing: 5

    Item {
        width: parent.width
        height: libelle.implicitHeight

        Text {
            id: libelle
            anchors.left: parent.left
            anchors.right: chiffre.left
            anchors.rightMargin: Theme.espaceMoyen
            textFormat: Text.PlainText
            text: racine.nom
            elide: Text.ElideRight
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(12)
            renderType: Text.NativeRendering
        }
        Text {
            id: chiffre
            anchors.right: parent.right
            textFormat: Text.PlainText
            text: racine.valeur
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(12)
            renderType: Text.NativeRendering
        }
    }

    Rectangle {
        width: parent.width
        height: 5
        radius: 2.5
        color: Theme.surfaceContainerHighest

        Rectangle {
            height: parent.height
            width: Math.max(parent.height, parent.width * Math.min(1, Math.max(0, racine.part)))
            radius: 2.5
            color: racine.couleur

            Behavior on width {
                enabled: Theme.niveauAnim > 0
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
        }
    }
}
