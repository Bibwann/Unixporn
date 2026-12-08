import QtQuick
import qs.services

// Liste déroulante WinUI 3 : bouton 32 px avec chevron ; la liste s'ouvre par-dessus, l'élément choisi
// placé sur le bouton, marqué d'un trait d'accent. `couche` : élément plein écran de la fenêtre où dessiner la liste.
Item {
    id: l

    property var choix: []          // [{ valeur, texte }]
    property string valeur: ""
    property Item couche
    signal choisi(string valeur)

    readonly property int index: Math.max(0, choix.findIndex(c => c.valeur === valeur))
    property bool ouverte: false

    implicitWidth: Math.max(140, mesure.width + 56)
    implicitHeight: 32

    Text { id: mesure; visible: false; font.family: Theme.police; font.pixelSize: 14
        text: l.choix.reduce((a, c) => c.texte.length > a.length ? c.texte : a, "") }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rayonPetit
        color: zone.pressed ? "#08ffffff" : zone.containsMouse ? "#15ffffff" : "#0fffffff"
        border.color: "#12ffffff"
        Rectangle { anchors.bottom: parent.bottom; x: 1; width: parent.width - 2; height: 1; color: "#23ffffff" }
        Text {
            x: 11
            anchors.verticalCenter: parent.verticalCenter
            text: l.choix[l.index]?.texte ?? ""
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 14
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: ""
            font.family: Theme.icones
            font.pixelSize: 12
            color: Theme.texteSecondaire
        }
        MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: l.ouverte = true }
    }

    // capteur et liste, dessinés dans la couche de la fenêtre pour passer au-dessus des autres cartes
    MouseArea {
        parent: l.couche
        anchors.fill: parent
        visible: l.ouverte
        z: 100
        onClicked: l.ouverte = false
    }
    Rectangle {
        parent: l.couche
        visible: l.ouverte
        z: 101
        readonly property point origine: l.couche ? l.mapToItem(l.couche, 0, 0) : Qt.point(0, 0)
        x: origine.x - 4
        y: origine.y - 4 - l.index * 36
        width: l.width + 8
        height: l.choix.length * 36 + 8
        radius: Theme.rayon
        color: "#f02c2c2c"
        border.color: "#1affffff"
        opacity: l.ouverte ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        Column {
            x: 4; y: 4
            width: parent.width - 8
            Repeater {
                model: l.choix
                Rectangle {
                    required property var modelData
                    required property int index
                    width: parent.width
                    height: 36
                    radius: Theme.rayonPetit
                    color: zoneEl.pressed ? Theme.appui : (zoneEl.containsMouse || index === l.index) ? Theme.survol : "transparent"
                    Rectangle {
                        visible: index === l.index
                        width: 3; height: 16; radius: 1.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.accentClair
                    }
                    Text {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.texte
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 14
                    }
                    MouseArea {
                        id: zoneEl
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            l.ouverte = false;
                            l.choisi(modelData.valeur);
                        }
                    }
                }
            }
        }
    }
}
