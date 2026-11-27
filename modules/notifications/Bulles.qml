import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

PanelWindow {
    id: racine

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "basti-notifications"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins {
        top: Theme.hauteurBarre + Theme.espaceMoyen
        right: Theme.espaceGrand
    }
    implicitWidth: 380
    // fenêtre à la taille des bulles : une fenêtre transparente plus grande serait floutée par KWin
    implicitHeight: Math.max(1, vue.contentHeight)
    visible: vue.count > 0
    color: "transparent"
    mask: Region { item: vue }

    ListModel {
        id: modele
    }

    function retirer(id) {
        for (let i = 0; i < modele.count; i++) {
            if (modele.get(i).nid === id) {
                modele.remove(i);
                return;
            }
        }
    }

    Connections {
        target: Notifs

        function onRecue(notif) {
            racine.retirer(notif.id);
            modele.insert(0, { "nid": notif.id });
        }
    }

    Connections {
        target: Notifs.liste

        function onValuesChanged() {
            for (let i = modele.count - 1; i >= 0; i--) {
                if (Notifs.trouver(modele.get(i).nid) === null)
                    modele.remove(i);
            }
        }
    }

    ListView {
        id: vue

        width: parent.width
        height: contentHeight
        interactive: false
        model: modele
        spacing: 0

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: 400; duration: Theme.dureeNormale; easing.type: Theme.courbeEmphase.type; easing.bezierCurve: Theme.courbeEmphase.bezierCurve }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.dureeNormale }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; to: 400; duration: Theme.dureeNormale; easing.type: Theme.courbe }
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.dureeNormale }
            }
        }
        displaced: Transition {
            NumberAnimation { properties: "y"; duration: Theme.dureeNormale; easing.type: Theme.courbeEmphase.type; easing.bezierCurve: Theme.courbeEmphase.bezierCurve }
        }

        delegate: Bulle {
            id: bulle

            required property int nid
            notif: Notifs.trouver(nid)
            onFermer: racine.retirer(nid)
        }
    }
}
