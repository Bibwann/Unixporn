import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Fond d'écran : image choisie (ui regler windows fond …), sinon « Bloom » de Windows 11 copié depuis la partition Windows.
PanelWindow {
    required property ShellScreen modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "windows-fond"
    color: "#0b1a36"

    Image {
        anchors.fill: parent
        source: "file://" + (Reglages.valeur("fond") || Quickshell.env("HOME") + "/.local/share/basti-windows/fond.jpg")
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: parent.width
        asynchronous: true
    }
}
