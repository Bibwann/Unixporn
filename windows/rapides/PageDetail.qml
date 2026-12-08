import QtQuick
import qs.services

// Page détaillée des paramètres rapides (Wi-Fi, Bluetooth, sortie son) : flèche retour, titre, interrupteur,
// liste cliquable, lien vers les paramètres en pied. Elle entre en glissant depuis la droite, comme sous Windows.
Item {
    id: p

    property string titre: ""
    property bool interrupteur: false
    property bool actif: false
    property var elements: []          // { glyphe, titre, detail, connecte, objet }
    property string lien: ""

    signal retour
    signal basculer
    signal choisir(var element)
    signal ouvrirLien

    anchors.fill: parent

    property real decalage: 0
    onVisibleChanged: if (visible) entree.restart()
    NumberAnimation {
        id: entree
        target: p; property: "decalage"; from: 40; to: 0
        duration: 250
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree
    }

    Item {
        x: p.decalage
        width: parent.width
        height: parent.height
        opacity: 1 - p.decalage / 40

        Row {
            id: tete
            x: 12; y: 16
            height: 40
            spacing: 4
            Rectangle {
                width: 40; height: 36
                anchors.verticalCenter: parent.verticalCenter
                radius: Theme.rayonPetit
                color: zoneRetour.pressed ? Theme.appui : zoneRetour.containsMouse ? Theme.survol : "transparent"
                Text { anchors.centerIn: parent; text: ""; font.family: Theme.icones; font.pixelSize: 14; color: Theme.texte }
                MouseArea { id: zoneRetour; anchors.fill: parent; hoverEnabled: true; onClicked: p.retour() }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: p.titre
                font.family: Theme.police
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: Theme.texte
            }
        }

        // interrupteur WinUI : pilule 40×20, pouce de 12 px (14 au survol)
        Item {
            visible: p.interrupteur
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: tete.verticalCenter
            width: 40; height: 20
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: p.actif ? Theme.accentClair : zoneInter.containsMouse ? "#0fffffff" : "transparent"
                border.color: p.actif ? "transparent" : "#9effffff"
                Rectangle {
                    property real d: zoneInter.pressed ? 14 : zoneInter.containsMouse ? 14 : 12
                    width: zoneInter.pressed ? 17 : d
                    height: d
                    radius: d / 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: p.actif ? parent.width - width - 4 : 4
                    color: p.actif ? "#e6000000" : "#cdffffff"
                    Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on d { NumberAnimation { duration: 100 } }
                }
            }
            MouseArea { id: zoneInter; anchors.fill: parent; hoverEnabled: true; onClicked: p.basculer() }
        }

        ListView {
            id: liste
            x: 12
            y: tete.y + tete.height + 12
            width: parent.width - 24
            height: parent.height - y - piedPage.height - 8
            clip: true
            spacing: 2
            model: p.elements
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                required property var modelData
                width: liste.width
                height: modelData.detail ? 56 : 44
                radius: Theme.rayonPetit
                color: zoneEl.pressed ? Theme.appui : (zoneEl.containsMouse || modelData.connecte) ? Theme.survol : "transparent"

                Rectangle {   // trait d'accent de l'élément actif
                    visible: modelData.connecte
                    x: 0; width: 3; height: 16; radius: 1.5
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.accentClair
                }
                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.glyphe
                    font.family: Theme.icones
                    font.pixelSize: 16
                    color: Theme.texte
                }
                Column {
                    x: 48
                    width: parent.width - 60
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        width: parent.width
                        text: modelData.titre
                        elide: Text.ElideRight
                        font.family: Theme.police
                        font.pixelSize: 14
                        color: Theme.texte
                    }
                    Text {
                        visible: text !== ""
                        text: modelData.detail
                        font.family: Theme.police
                        font.pixelSize: 12
                        color: Theme.texteSecondaire
                    }
                }
                MouseArea { id: zoneEl; anchors.fill: parent; hoverEnabled: true; onClicked: p.choisir(modelData) }
            }
        }

        Text {
            visible: p.elements.length === 0
            anchors.centerIn: liste
            text: p.interrupteur && !p.actif ? p.titre + " est désactivé" : "Aucun élément"
            font.family: Theme.police
            font.pixelSize: 12
            color: Theme.texteSecondaire
        }

        Rectangle {
            id: piedPage
            anchors.bottom: parent.bottom
            width: parent.width
            height: 48
            color: "transparent"
            clip: true
            // fond plus sombre, coins arrondis en bas seulement
            Rectangle { y: -Theme.rayon; width: parent.width; height: parent.height + Theme.rayon; radius: Theme.rayon; color: "#40000000" }
            Rectangle { width: parent.width; height: 1; color: Theme.bordure }
            Text {
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                text: p.lien
                font.family: Theme.police
                font.pixelSize: 12
                font.underline: zoneLien.containsMouse
                color: Theme.accentClair
                MouseArea { id: zoneLien; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.ouvrirLien() }
            }
        }
    }
}
