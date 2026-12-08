import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.barre

// Notifications « toast » de Windows 11 : en bas à droite, au-dessus de la barre, entrée par la droite.
PanelWindow {
    id: toasts

    property var visibles: []    // notifications affichées en toast (la liste complète va au centre de notifications)

    visible: visibles.length > 0
    anchors { bottom: true; right: true }
    margins.bottom: Theme.hauteurBarre + 12
    margins.right: 12
    implicitWidth: 364 + 24
    implicitHeight: Math.max(1, pile.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "windows-toasts"

    BackgroundEffect.blurRegion: Region { item: pile }

    function retirer(notif) {
        visibles = visibles.filter(n => n !== notif);
    }

    Connections {
        target: Notifs
        function onRecue(notif) {
            toasts.visibles = [notif].concat(toasts.visibles).slice(0, 3);
        }
    }

    Column {
        id: pile
        anchors.right: parent.right
        spacing: 12

        Repeater {
            model: toasts.visibles
            Rectangle {
                id: toast
                required property var modelData
                readonly property var notif: modelData

                width: 364
                height: contenu.implicitHeight + 32
                radius: Theme.rayon
                color: Theme.acrylique
                border.color: Theme.bordure
                x: 400
                Component.onCompleted: entree.start()
                NumberAnimation on x {
                    id: entree
                    running: false
                    to: 0; duration: 320
                    easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree
                }

                Timer {
                    running: !survol.containsMouse && toast.notif.urgency !== 2
                    interval: 6000
                    onTriggered: toasts.retirer(toast.notif)
                }
                Connections {
                    target: toast.notif
                    function onClosed() { toasts.retirer(toast.notif); }
                }

                MouseArea {
                    id: survol
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        const defaut = toast.notif.actions.find(a => a.identifier === "default");
                        if (defaut) defaut.invoke();
                        toasts.retirer(toast.notif);
                    }
                }

                Column {
                    id: contenu
                    x: 16; y: 14
                    width: parent.width - 32
                    spacing: 10

                    Row {
                        spacing: 8
                        Image {
                            width: 16; height: 16; sourceSize: Qt.size(32, 32)
                            source: Quickshell.iconPath(toast.notif.appIcon || toast.notif.desktopEntry || "", "dialog-information")
                        }
                        Text { text: toast.notif.appName; color: Theme.texteSecondaire; font.family: Theme.police; font.pixelSize: 12 }
                    }
                    Row {
                        spacing: 14
                        width: parent.width
                        Image {
                            visible: toast.notif.image !== ""
                            width: visible ? 48 : 0; height: 48
                            source: toast.notif.image
                            fillMode: Image.PreserveAspectCrop
                        }
                        Column {
                            width: parent.width - (toast.notif.image !== "" ? 62 : 0)
                            spacing: 2
                            Text {
                                width: parent.width
                                text: toast.notif.summary
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                visible: text !== ""
                                text: Notifs.texteSur(toast.notif.body)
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
                        visible: toast.notif.actions.some(a => a.identifier !== "default")
                        spacing: 8
                        width: parent.width
                        Repeater {
                            model: toast.notif.actions.filter(a => a.identifier !== "default")
                            Rectangle {
                                required property var modelData
                                width: (contenu.width - 8 * (toast.notif.actions.length - 1)) / Math.max(1, toast.notif.actions.filter(a => a.identifier !== "default").length)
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

                // fermer (au survol, en haut à droite)
                BoutonBarre {
                    visible: survol.containsMouse || containsMouse
                    property bool containsMouse: survole
                    anchors.verticalCenter: undefined
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 6
                    largeur: 28
                    height: 28
                    onClic: toast.notif.dismiss()
                    Glyphe { anchors.centerIn: parent; code: ""; repli: "window-close"; taille: 10 }
                }
            }
        }
    }
}
