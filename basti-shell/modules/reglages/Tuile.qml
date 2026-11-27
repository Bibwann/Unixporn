import QtQuick
import qs.services

Item {
    id: racine

    property string icone: ""
    property string etiquette: ""
    property bool active: false
    property bool disponible: true

    signal clique

    implicitHeight: 64

    onActiveChanged: {
        if (Theme.niveauAnim >= 2 && active)
            rebond.restart();
    }
    opacity: disponible ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        radius: racine.active ? Theme.rayonGrand : height / 2
        color: racine.active ? Theme.primaryContainer : (zone.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
        scale: zone.pressed ? 0.96 : 1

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
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: Theme.espaceGrand
            spacing: Theme.espaceMoyen

            Text {
                id: pictogramme

                anchors.verticalCenter: parent.verticalCenter
                text: racine.icone
                color: racine.active ? Theme.surPrimaryContainer : Theme.texte
                font.family: Theme.policeIcones
                font.pixelSize: 24

                // à l'activation : petit rebond (niveau 2), tour complet en plus (niveau 3)
                SequentialAnimation {
                    id: rebond

                    ParallelAnimation {
                        NumberAnimation { target: pictogramme; property: "scale"; to: 0.6; duration: 0 }
                        NumberAnimation { target: pictogramme; property: "rotation"; to: Theme.niveauAnim >= 3 ? -180 : -25; duration: 0 }
                    }
                    ParallelAnimation {
                        NumberAnimation { target: pictogramme; property: "scale"; to: 1; duration: Theme.dureeNormale * 1.5; easing.type: Easing.OutBack; easing.overshoot: Theme.rebond + 1 }
                        NumberAnimation { target: pictogramme; property: "rotation"; to: 0; duration: Theme.dureeNormale * 1.5; easing.type: Easing.OutBack; easing.overshoot: Theme.rebond }
                    }
                }

                Behavior on color {
                    ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: racine.etiquette
                color: racine.active ? Theme.surPrimaryContainer : Theme.texte
                font.family: Theme.policeTexte
                renderType: Text.NativeRendering
                font.pixelSize: 12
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
            enabled: racine.disponible
            cursorShape: Qt.PointingHandCursor
            onClicked: racine.clique()
        }
    }
}
