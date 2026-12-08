import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Notifications « toast » de Windows 11 : en bas à droite, au-dessus de la barre, entrée par la droite.
PanelWindow {
    id: toasts

    property var visibles: []    // notifications affichées en toast (la liste complète va au centre de notifications)

    visible: visibles.length > 0 && Panneaux.ouvert !== "notifications"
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
            CarteNotif {
                id: toast
                required property var modelData
                notif: modelData

                width: 364
                color: Theme.acrylique
                x: 400
                Component.onCompleted: entree.start()
                onActivee: toasts.retirer(toast.notif)
                NumberAnimation on x {
                    id: entree
                    running: false
                    to: 0; duration: 320
                    easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree
                }

                Timer {
                    running: !toast.survolee && toast.notif.urgency !== 2
                    interval: 6000
                    onTriggered: toasts.retirer(toast.notif)
                }
                Connections {
                    target: toast.notif
                    function onClosed() { toasts.retirer(toast.notif); }
                }
            }
        }
    }
}
