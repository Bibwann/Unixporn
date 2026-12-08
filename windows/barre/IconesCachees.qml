import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import qs.services

// Icônes cachées de la zone de notification (la flèche ^ de la barre) : petit panneau en grille au-dessus
// de la flèche. Clic : l'appli ; clic droit : le menu de l'appli elle-même, comme sous Windows.
Scope {
    id: cachees

    property real centreX: 0              // centre de la flèche, en coordonnées d'écran
    readonly property bool ouvert: Panneaux.ouvert === "icones"
    readonly property var elements: SystemTray.items.values.filter(i => i.status !== Status.Passive)
    property real progression: 0

    onOuvertChanged: {
        if (ouvert) {
            fermeture.stop();
            ouverture.restart();
        } else {
            ouverture.stop();
            fermeture.restart();
        }
    }
    NumberAnimation {
        id: ouverture
        target: cachees; property: "progression"; from: 0; to: 1
        duration: 200
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree
    }
    NumberAnimation {
        id: fermeture
        target: cachees; property: "progression"; to: 0
        duration: 100
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeSortie
    }

    PanelWindow {
        visible: cachees.ouvert
        anchors { top: true; left: true; right: true; bottom: true }
        margins.bottom: Theme.hauteurBarre
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "windows-capteur"
        MouseArea { anchors.fill: parent; onClicked: Panneaux.fermer() }
    }

    PanelWindow {
        id: fenetre

        readonly property int colonnes: Math.min(5, Math.max(1, cachees.elements.length))
        visible: cachees.ouvert || cachees.progression > 0.001
        anchors { bottom: true; left: true }
        margins.bottom: Theme.hauteurBarre + 8
        margins.left: Math.max(8, Math.min((screen?.width ?? 1920) - implicitWidth - 8, cachees.centreX - implicitWidth / 2))
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: colonnes * 40 + 16
        implicitHeight: Math.max(1, Math.ceil(cachees.elements.length / colonnes)) * 40 + 16
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "windows-icones"

        BackgroundEffect.blurRegion: Region { item: cadre; radius: Theme.rayon }

        Rectangle {
            id: cadre
            width: parent.width
            height: parent.height
            y: (1 - cachees.progression) * 12
            opacity: cachees.progression
            radius: Theme.rayon
            color: "#f02c2c2c"
            border.color: "#1affffff"

            Text {
                visible: cachees.elements.length === 0
                anchors.centerIn: parent
                text: ""
                font.family: Theme.icones
                font.pixelSize: 12
                color: Theme.texteTertiaire
            }

            Grid {
                x: 8; y: 8
                columns: fenetre.colonnes
                Repeater {
                    model: cachees.elements
                    Rectangle {
                        id: case_
                        required property SystemTrayItem modelData
                        width: 40; height: 40
                        radius: Theme.rayonPetit
                        color: zone.pressed ? Theme.appui : zone.containsMouse ? Theme.survol : "transparent"
                        Image {
                            anchors.centerIn: parent
                            width: 16; height: 16
                            sourceSize: Qt.size(32, 32)
                            source: case_.modelData.icon
                        }
                        MouseArea {
                            id: zone
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: e => {
                                const item = case_.modelData;
                                if (e.button === Qt.MiddleButton) {
                                    item.secondaryActivate();
                                } else if (e.button === Qt.RightButton || item.onlyMenu) {
                                    if (item.hasMenu) {
                                        const p = case_.mapToItem(null, 0, 0);
                                        item.display(fenetre, p.x, p.y);
                                    }
                                } else {
                                    item.activate();
                                    Panneaux.fermer();
                                }
                            }
                            onWheel: e => case_.modelData.scroll(e.angleDelta.y, false)
                        }
                    }
                }
            }
        }
    }
}
