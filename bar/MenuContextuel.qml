import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.panneau
import qs.services

// Menu contextuel maison : PopupWindow animée sous un élément, fermée par clic dehors ou Échap.
// ouvrir(item, entrees, x, y) : x, y = point d'ancrage dans item. Entrée : {icone, texte, action, coche, danger, confirmer, sep, sous}.
Item {
    id: racine

    property ShellScreen ecran
    property bool ouvert: false
    property Item cible
    property var entrees: []

    function ouvrir(item, liste, x, y) {
        racine.entrees = liste;
        popup.anchor.item = item;
        popup.anchor.rect.x = x;
        popup.anchor.rect.y = y;
        racine.ouvert = true;
    }

    function fermer() {
        racine.ouvert = false;
    }

    PanelWindow {
        id: capteur
        screen: racine.ecran
        visible: racine.ouvert || voile.opacity > 0.002
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "basti-menu-capteur"
        WlrLayershell.keyboardFocus: racine.ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        BackgroundEffect.blurRegion: voile.flou ? regionVoile : regionVide

        Region {
            id: regionVoile
            item: voile
        }
        Region {
            id: regionVide
            width: 0
            height: 0
        }

        Voile {
            id: voile
            progression: racine.ouvert ? 1 : 0

            Behavior on progression {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: racine.fermer()
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: racine.fermer()
        }
    }

    PopupWindow {
        id: popup
        visible: racine.ouvert || carte.opacity > 0.01
        color: "transparent"
        implicitWidth: 232 + 2 * Theme.espacePetit
        implicitHeight: colonne.implicitHeight + 2 * Theme.espacePetit + 2 * Theme.espacePetit

        anchor.rect.width: 1
        anchor.rect.height: 1
        anchor.edges: Edges.Top | Edges.Left
        anchor.gravity: Edges.Bottom | Edges.Right
        anchor.adjustment: PopupAdjustment.Slide

        Rectangle {
            id: carte
            x: Theme.espacePetit
            y: Theme.espacePetit
            width: 232
            height: colonne.implicitHeight + 2 * Theme.espacePetit
            radius: Theme.rayonMoyen
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Theme.outlineVariant
            opacity: racine.ouvert ? 1 : 0
            scale: racine.ouvert || Theme.niveauAnim < 2 ? 1 : 0.94
            transformOrigin: Item.TopLeft
            transform: Translate { y: racine.ouvert ? 0 : (Theme.niveauAnim >= 1 ? -8 : 0)
                Behavior on y { NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce } }
            }

            Behavior on opacity {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
            Behavior on scale {
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }

            Column {
                id: colonne
                x: Theme.espacePetit
                y: Theme.espacePetit
                width: 232 - 2 * Theme.espacePetit

                Repeater {
                    model: racine.entrees

                    LigneMenu {
                        required property var modelData
                        entree: modelData
                        onChoisi: e => {
                            racine.fermer();
                            if (e.action)
                                e.action();
                        }
                    }
                }
            }
        }
    }
}
