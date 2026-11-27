import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

PanelWindow {
    id: racine

    required property string nom
    property int largeurPanneau: 420
    property int hauteurPanneau: 0
    default property alias contenu: zone.data

    readonly property bool ouvert: Etat.panneau === nom
    property real progression: ouvert ? 1 : 0

    signal ouverture

    Behavior on progression {
        NumberAnimation {
            duration: Theme.dureeLente
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.courbeEmphase.bezierCurve
        }
    }

    visible: ouvert || progression > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "basti-shell-" + nom
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    margins.left: Theme.largeurBarre

    onOuvertChanged: {
        if (ouvert) {
            ouverture();
            fond.forceActiveFocus();
        }
    }

    FocusScope {
        id: fond
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: Etat.fermer()

        MouseArea {
            anchors.fill: parent
            onClicked: Etat.fermer()
        }

        Item {
            id: panneau
            width: racine.largeurPanneau
            height: racine.hauteurPanneau > 0 ? racine.hauteurPanneau : parent.height
            y: (parent.height - height) / 2
            x: -width * (1 - racine.progression)
            opacity: racine.progression
            clip: true

            Rectangle {
                x: -Theme.rayonGrand
                width: parent.width + Theme.rayonGrand
                height: parent.height
                radius: Theme.rayonGrand
                color: Theme.surface
            }

            MouseArea {
                anchors.fill: parent
            }

            Item {
                id: zone
                anchors.fill: parent
            }
        }
    }
}
