import QtQuick
import Quickshell
import qs.services
import qs.barre

// Carte de notification de Windows 11, partagée par les toasts et le centre de notifications :
// appli et heure, titre, texte, image, boutons d'action ; croix au survol.
Rectangle {
    id: carte

    required property var notif
    property bool enTete: true        // nom de l'appli en haut (le centre le met une fois par groupe)
    signal activee                    // clic sur la carte (action par défaut lancée)

    readonly property var actions: notif.actions.filter(a => a.identifier !== "default")
    readonly property bool survolee: survol.containsMouse || fermer.survole

    height: contenu.implicitHeight + 28
    radius: Theme.rayon
    border.color: Theme.bordure

    MouseArea {
        id: survol
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            carte.notif.actions.find(a => a.identifier === "default")?.invoke();
            carte.activee();
        }
    }

    Column {
        id: contenu
        x: 16; y: 14
        width: parent.width - 32
        spacing: 10

        Row {
            visible: carte.enTete
            spacing: 8
            Image {
                width: 16; height: 16; sourceSize: Qt.size(32, 32)
                source: Quickshell.iconPath(carte.notif.appIcon || carte.notif.desktopEntry || "", "dialog-information")
            }
            Text { text: carte.notif.appName; color: Theme.texteSecondaire; font.family: Theme.police; font.pixelSize: 12 }
        }
        Row {
            spacing: 14
            width: parent.width
            Image {
                visible: carte.notif.image !== ""
                width: visible ? 48 : 0; height: 48
                source: carte.notif.image
                fillMode: Image.PreserveAspectCrop
            }
            Column {
                width: parent.width - (carte.notif.image !== "" ? 62 : 0)
                spacing: 2
                Text {
                    width: parent.width - 24
                    text: carte.notif.summary
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: Notifs.texteSur(carte.notif.body)
                    textFormat: Text.StyledText
                    color: Theme.texteSecondaire
                    font.family: Theme.police
                    font.pixelSize: 14
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
            }
        }
        Row {
            visible: carte.actions.length > 0
            spacing: 8
            Repeater {
                model: carte.actions
                Rectangle {
                    required property var modelData
                    width: (contenu.width - 8 * (carte.actions.length - 1)) / Math.max(1, carte.actions.length)
                    height: 32
                    radius: Theme.rayonPetit
                    color: zoneAction.containsMouse ? Theme.carteSurvol : Theme.carte
                    border.color: Theme.bordure
                    Text { anchors.centerIn: parent; text: modelData.text; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                    MouseArea { id: zoneAction; anchors.fill: parent; hoverEnabled: true; onClicked: modelData.invoke() }
                }
            }
        }
    }

    Text {
        visible: !carte.survolee
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 14
        text: Notifs.heure(carte.notif.id)
        color: Theme.texteSecondaire
        font.family: Theme.police
        font.pixelSize: 12
    }

    BoutonBarre {
        id: fermer
        visible: carte.survolee
        anchors.verticalCenter: undefined
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6
        largeur: 28
        height: 28
        onClic: carte.notif.dismiss()
        Glyphe { anchors.centerIn: parent; code: ""; repli: "window-close"; taille: 10 }
    }
}
