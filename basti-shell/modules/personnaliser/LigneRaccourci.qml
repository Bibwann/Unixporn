import QtQuick
import qs.services

// Ligne du tableau des raccourcis : combinaisons (séparées par « | », touches par « + ») et action.
Item {
    id: racine

    property string touches: ""
    property string action: ""

    width: parent ? parent.width : 0
    height: 36

    Row {
        id: combinaisons
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Repeater {
            model: racine.touches.split(" | ")

            Row {
                id: combo
                required property string modelData
                required property int index
                spacing: 4

                Text {
                    visible: combo.index > 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: "ou"
                    color: Theme.texteSecondaire
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.tailleTexte - 2
                    renderType: Text.NativeRendering
                }
                Repeater {
                    model: combo.modelData.split("+")
                    Touche {
                        required property string modelData
                        anchors.verticalCenter: parent.verticalCenter
                        texte: modelData
                    }
                }
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 250
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: racine.action
        elide: Text.ElideRight
        color: Theme.texte
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        renderType: Text.NativeRendering
    }
}
