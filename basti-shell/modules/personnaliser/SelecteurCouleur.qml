import QtQuick
import qs.services

// Pastilles tirées de la palette + champ hex.
Column {
    id: racine

    property string valeur: "#ffb690"
    signal choisie(string c)

    spacing: 8

    readonly property var palette: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.primaryContainer, Theme.error,
        "#ffb690", "#8ecbff", "#9be8a8", "#f5a3d0", "#ffd86b", "#c3b1ff", "#ff8a80"]

    function valide(t) {
        return /^#[0-9a-fA-F]{6}$/.test(t);
    }

    Flow {
        width: 300
        spacing: 8

        Repeater {
            model: racine.palette

            delegate: Rectangle {
                id: pastille

                required property var modelData
                readonly property bool actif: Qt.colorEqual(modelData, racine.valeur)

                width: 28
                height: 28
                radius: 14
                color: modelData
                border.width: actif ? 3 : 0
                border.color: Theme.texte
                scale: zone.pressed ? 0.88 : (zone.containsMouse ? 1.12 : 1)

                Behavior on scale {
                    NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
                }

                MouseArea {
                    id: zone

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: racine.choisie(Qt.rgba(pastille.color.r, pastille.color.g, pastille.color.b, 1).toString())
                }
            }
        }
    }

    Row {
        spacing: 8

        Rectangle {
            width: 32
            height: 32
            radius: 8
            color: racine.valide(champ.text) ? champ.text : racine.valeur
            border.width: 1
            border.color: Theme.outline
        }

        Rectangle {
            width: 110
            height: 32
            radius: 8
            color: Theme.surfaceContainerHigh
            border.width: champ.activeFocus ? 2 : 0
            border.color: racine.valide(champ.text) ? Theme.primary : Theme.error

            TextInput {
                id: champ

                anchors.fill: parent
                anchors.margins: 8
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.texte
                font.family: Theme.policeTexte
                font.pixelSize: Theme.tailleTexte
                maximumLength: 7
                selectByMouse: true
                renderType: Text.NativeRendering
                Binding {
                    target: champ
                    property: "text"
                    value: racine.valeur
                    when: !champ.activeFocus
                }
                onTextEdited: {
                    if (racine.valide(text))
                        racine.choisie(text.toLowerCase());
                }
                onEditingFinished: text = racine.valeur
            }
        }
    }
}
