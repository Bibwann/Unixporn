import QtQuick
import qs.modules.bulles
import qs.services

Item {
    id: racine

    property string bulle: ""       // type de bulle que cet élément peut devenir

    property string icone: ""
    property string etiquette: ""
    property string sousTitre: ""
    property bool active: false
    property bool disponible: true
    property bool aMenu: false
    property bool ouvert: false
    property string iconeMenu: "chevron_right"

    signal clique
    signal menu
    signal clicDroit

    implicitHeight: 62

    onActiveChanged: {
        if (Theme.niveauAnim >= 2 && active)
            rebond.restart();
    }
    opacity: disponible ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        radius: racine.active || racine.ouvert ? Theme.rayonGrand : Theme.rayonMoyen + 4
        color: racine.active ? Theme.primaryContainer : (zone.containsMouse || zoneMenu.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
        border.width: racine.ouvert ? 1 : 0
        border.color: Theme.primary
        scale: (zone.pressed || zoneMenu.pressed) ? 0.97 : 1

        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }

        // zone principale : bascule ON/OFF (clic gauche) ou paramètres (clic droit)
        Item {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: racine.aMenu ? sep.left : parent.right

            Row {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 6
                spacing: 8

                Text {
                    id: pictogramme

                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: racine.icone
                    color: racine.active ? Theme.surPrimaryContainer : Theme.texte
                    font.family: Theme.policeIcones
                    font.pixelSize: Theme.px(22)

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

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - pictogramme.width - parent.spacing
                    spacing: 1

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        text: racine.etiquette
                        color: racine.active ? Theme.surPrimaryContainer : Theme.texte
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: Theme.px(12)
                        font.weight: Font.Medium
                        elide: Text.ElideRight

                        Behavior on color {
                            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                        }
                    }

                    Text {
                        visible: racine.sousTitre !== ""
                        width: parent.width
                        textFormat: Text.PlainText
                        text: racine.sousTitre
                        color: racine.active ? Qt.alpha(Theme.surPrimaryContainer, 0.78) : Theme.texteSecondaire
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: Theme.px(10)
                        elide: Text.ElideRight
                    }
                }
            }

            MouseArea {
                id: zone

                anchors.fill: parent
                hoverEnabled: true
                enabled: racine.disponible
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton)
                        racine.clicDroit();
                    else
                        racine.clique();
                }
            }
        }

        Rectangle {
            id: sep

            visible: racine.aMenu
            anchors.right: boutonMenu.left
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 26
            color: racine.active ? Qt.alpha(Theme.surPrimaryContainer, 0.2) : Theme.outlineVariant
        }

        Item {
            id: boutonMenu

            visible: racine.aMenu
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 30

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: racine.iconeMenu
                color: racine.active ? Theme.surPrimaryContainer : Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(18)
                rotation: racine.iconeMenu === "chevron_right" && racine.ouvert ? 90 : 0

                Behavior on rotation {
                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
                }
            }

            MouseArea {
                id: zoneMenu

                anchors.fill: parent
                hoverEnabled: true
                enabled: racine.disponible
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton)
                        racine.clicDroit();
                    else
                        racine.menu();
                }
            }
        }
    }

    PastilleBulle { type: racine.bulle }
}
