import QtQuick
import qs.modules.bulles
import qs.services

// bouton pleine largeur : pictogramme + libellé
Item {
    id: racine

    property string bulle: ""       // type de bulle que cet élément peut devenir

    property string icone: ""
    property string etiquette: ""

    signal clique

    implicitHeight: 44

    Rectangle {
        anchors.fill: parent
        radius: zone.containsMouse ? Theme.rayonMoyen : height / 2
        color: zone.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh
        scale: zone.pressed ? 0.97 : 1

        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }

        Row {
            anchors.centerIn: parent
            spacing: racine.etiquette !== "" ? Theme.espaceMoyen : 0

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: racine.icone
                color: zone.containsMouse ? Theme.surPrimaryContainer : Theme.texte
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(20)
                rotation: zone.containsMouse && Theme.niveauAnim >= 3 ? 20 : 0

                Behavior on color {
                    ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                }
                Behavior on rotation {
                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
                }
            }

            Text {
                visible: racine.etiquette !== ""
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: racine.etiquette
                color: zone.containsMouse ? Theme.surPrimaryContainer : Theme.texte
                font.family: Theme.policeTexte
                renderType: Text.NativeRendering
                font.pixelSize: Theme.px(13)
                font.weight: Font.Medium

                Behavior on color {
                    ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                }
            }
        }

        MouseArea {
            id: zone

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: racine.clique()
        }
    }

    PastilleBulle { type: racine.bulle }
}
