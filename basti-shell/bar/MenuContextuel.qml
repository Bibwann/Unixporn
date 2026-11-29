import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.panneau
import qs.services

// Menu contextuel maison : créé à la demande (LazyLoader), aucune surface Wayland au repos.
Item {
    id: racine

    property ShellScreen ecran
    property bool ouvert: false
    property bool garder: false
    property Item cible
    property Item ancreItem
    property real ancreX: 0
    property real ancreY: 0
    property var entrees: []
    property bool versHaut: false      // barre en bas : le menu s'ouvre au-dessus de son ancre

    function ouvrir(item, liste, x, y) {
        fermeture.stop();
        racine.entrees = liste;
        racine.ancreItem = item;
        racine.ancreX = x;
        racine.ancreY = y;
        racine.garder = true;
        racine.ouvert = true;
        if (chargeurMenu.item)
            chargeurMenu.item.majAncre();
    }

    function fermer() {
        racine.ouvert = false;
        fermeture.restart();
    }

    onAncreItemChanged: {
        if (!ancreItem && ouvert)
            fermer();
    }

    Timer {
        id: fermeture
        interval: 350
        onTriggered: {
            if (!racine.ouvert) {
                racine.garder = false;
                racine.cible = null;
                racine.ancreItem = null;
            }
        }
    }

    LazyLoader {
        id: chargeurMenu
        active: racine.ouvert || racine.garder

        Scope {
            function majAncre() {
                popup.anchor.updateAnchor();
            }

            // Capteur sur tous les écrans (un clic sur un moniteur secondaire ferme aussi le menu)
            Variants {
                model: Quickshell.screens

                PanelWindow {
                    required property ShellScreen modelData
                    readonly property bool principal: modelData === racine.ecran

                    screen: modelData
                    visible: true
                    anchors { top: true; bottom: true; left: true; right: true }
                    exclusionMode: ExclusionMode.Ignore
                    color: "transparent"
                    WlrLayershell.layer: WlrLayer.Top
                    WlrLayershell.namespace: "basti-menu-capteur"
                    WlrLayershell.keyboardFocus: principal && racine.ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

                    BackgroundEffect.blurRegion: principal && voile.flou ? regionVoile : regionVide

                    Region { id: regionVoile; item: voile }
                    Region { id: regionVide; width: 0; height: 0 }

                    Voile {
                        id: voile
                        visible: principal
                        progression: racine.ouvert ? 1 : 0

                        Behavior on progression {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }
                    }

                    Item {
                        anchors.fill: parent
                        focus: principal
                        Keys.onEscapePressed: racine.fermer()
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                        onPressed: racine.fermer()
                    }
                }
            }

            PopupWindow {
                id: popup
                visible: true
                color: "transparent"
                implicitWidth: 232 + 2 * Theme.espacePetit
                implicitHeight: colonne.implicitHeight + 4 * Theme.espacePetit

                anchor.item: racine.ancreItem
                anchor.rect.x: racine.ancreX
                anchor.rect.y: racine.versHaut && racine.ancreItem ? racine.ancreItem.height - racine.ancreY : racine.ancreY
                anchor.rect.width: 1
                anchor.rect.height: 1
                anchor.edges: Edges.Top | Edges.Left
                anchor.gravity: (racine.versHaut ? Edges.Top : Edges.Bottom) | Edges.Right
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
                    transformOrigin: racine.versHaut ? Item.BottomLeft : Item.TopLeft
                    transform: Translate {
                        y: racine.ouvert || Theme.niveauAnim < 1 ? 0 : (racine.versHaut ? 8 : -8)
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
                                    if (e.action)
                                        e.action();
                                    racine.fermer();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
