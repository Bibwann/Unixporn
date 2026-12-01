import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Au lancement d'une appli, son logo surgit au centre, grossit et s'efface.
PanelWindow {
    id: racine

    implicitWidth: 360
    implicitHeight: 360
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Connections {
        target: Etat
        function onLancement() { envol.restart(); }
    }
    Component.onCompleted: envol.start()

    Rectangle {
        id: halo
        anchors.centerIn: parent
        width: 150
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 3
        border.color: Theme.primary
        opacity: 0
    }

    Image {
        id: logo
        anchors.centerIn: parent
        width: 128
        height: 128
        sourceSize: Qt.size(320, 320)   // net jusqu'au bout du grossissement
        source: Adaptatif.icone(Etat.iconeLancee, "application-x-executable")
        opacity: 0
    }

    SequentialAnimation {
        id: envol

        ParallelAnimation {
            NumberAnimation { target: logo; property: "scale"; from: 0.35; to: 1; duration: 240 * Theme.facteurDuree; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
            NumberAnimation { target: logo; property: "opacity"; from: 0; to: 1; duration: 140 * Theme.facteurDuree }
        }
        PauseAnimation { duration: 90 * Theme.facteurDuree }
        ParallelAnimation {
            NumberAnimation { target: logo; property: "scale"; to: 2.3; duration: 380 * Theme.facteurDuree; easing.type: Easing.InCubic }
            NumberAnimation { target: logo; property: "opacity"; to: 0; duration: 380 * Theme.facteurDuree; easing.type: Easing.InQuad }
            NumberAnimation { target: halo; property: "width"; from: 140; to: 354; duration: 380 * Theme.facteurDuree; easing.type: Easing.OutCubic }
            NumberAnimation { target: halo; property: "opacity"; from: 0.7; to: 0; duration: 380 * Theme.facteurDuree }
        }
        ScriptAction { script: Etat.iconeLancee = "" }
    }
}
