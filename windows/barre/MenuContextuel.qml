import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Menu contextuel de Windows 11 au-dessus de la barre des tâches (clic droit sur la barre, une appli ou Démarrer) :
// acrylique arrondi, lignes de 36 px avec glyphe, séparateurs ; il monte de quelques pixels en apparaissant.
Scope {
    id: menu

    readonly property bool ouvert: Panneaux.ouvert === "menu"
    property real progression: 0

    // largeur : celle du plus long libellé ; colonne d'icônes seulement si une ligne en a une
    readonly property bool avecIcones: MenuContexte.elements.some(e => e.glyphe || (e.icone && !e.titre))
    property real largeur: 200
    TextMetrics { id: mesure; font.family: Theme.police; font.pixelSize: 14 }

    onOuvertChanged: {
        if (ouvert) {
            let maxi = 0;
            for (const e of MenuContexte.elements) {
                mesure.text = e.texte ?? "";
                maxi = Math.max(maxi, mesure.advanceWidth + (e.sousMenu ? 32 : 0));
            }
            largeur = Math.max(200, Math.ceil(maxi) + (avecIcones ? 40 : 12) + 24 + 8);
            fermeture.stop();
            ouverture.restart();
        } else {
            ouverture.stop();
            fermeture.restart();
        }
    }
    NumberAnimation {
        id: ouverture
        target: menu; property: "progression"; from: 0; to: 1
        duration: 200
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree
    }
    NumberAnimation {
        id: fermeture
        target: menu; property: "progression"; to: 0
        duration: 100
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeSortie
    }

    function executer(element) {
        Panneaux.fermer();
        element.action?.();
    }

    PanelWindow {
        visible: menu.ouvert
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "windows-capteur"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: Panneaux.fermer()
        }
    }

    PanelWindow {
        id: fenetre

        visible: menu.ouvert || menu.progression > 0.001
        anchors { bottom: true; left: true }
        margins.bottom: Theme.hauteurBarre + 8
        margins.left: {
            const largeurEcran = screen?.width ?? 1920;
            const voulu = MenuContexte.aGauche ? MenuContexte.x : MenuContexte.x - implicitWidth / 2;
            return Math.max(8, Math.min(largeurEcran - implicitWidth - 8, voulu));
        }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: menu.largeur
        implicitHeight: colonne.implicitHeight + 8
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "windows-menu"
        WlrLayershell.keyboardFocus: menu.ouvert ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        BackgroundEffect.blurRegion: Region { item: cadre; radius: Theme.rayon }

        Rectangle {
            id: cadre
            width: parent.width
            height: parent.height
            y: (1 - menu.progression) * 12
            opacity: menu.progression
            radius: Theme.rayon
            color: "#f02c2c2c"
            border.color: "#1affffff"
            focus: menu.ouvert
            Keys.onEscapePressed: Panneaux.fermer()

            Column {
                id: colonne
                x: 4; y: 4
                width: parent.width - 8

                Repeater {
                    model: MenuContexte.elements
                    Loader {
                        required property var modelData
                        width: colonne.width
                        sourceComponent: modelData.separateur ? separateur : modelData.titre ? titre : ligne
                        property var element: modelData
                    }
                }
            }
        }
    }

    Component {
        id: separateur
        Item {
            implicitHeight: 9
            Rectangle { y: 4; x: -4; width: parent.width + 8; height: 1; color: "#14ffffff" }
        }
    }

    Component {
        id: titre
        Item {
            implicitHeight: 40
            Image {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16; sourceSize: Qt.size(32, 32)
                source: Quickshell.iconPath(parent.parent.element.icone ?? "", "application-x-executable")
            }
            Text {
                id: texteTitre
                x: 40
                anchors.verticalCenter: parent.verticalCenter
                text: parent.parent.element.texte
                color: Theme.texteSecondaire
                font.family: Theme.police
                font.pixelSize: 12
            }
        }
    }

    Component {
        id: ligne
        Rectangle {
            id: l
            readonly property var el: parent.element
            implicitHeight: 36
            radius: Theme.rayonPetit
            color: zone.pressed ? Theme.appui : zone.containsMouse ? Theme.survol : "transparent"

            Text {
                visible: !!l.el.glyphe
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                text: l.el.glyphe ?? ""
                font.family: Theme.icones
                font.pixelSize: 16
                color: l.el.danger ? "#ff99a4" : Theme.texte
            }
            Image {
                visible: !l.el.glyphe && !!l.el.icone
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16; sourceSize: Qt.size(32, 32)
                source: l.el.icone ? Quickshell.iconPath(l.el.icone, "application-x-executable") : ""
            }
            Text {
                id: texteLigne
                x: menu.avecIcones ? 40 : 12
                anchors.verticalCenter: parent.verticalCenter
                text: l.el.texte
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 14
            }
            Text {
                visible: !!l.el.sousMenu
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: ""
                font.family: Theme.icones
                font.pixelSize: 12
                color: Theme.texte
            }
            MouseArea {
                id: zone
                anchors.fill: parent
                hoverEnabled: true
                onClicked: menu.executer(l.el)
            }
        }
    }
}
