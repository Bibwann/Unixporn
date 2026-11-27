import QtQuick
import Quickshell
import qs.services

Carte {
    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }

    readonly property var langue: Qt.locale("fr_FR")

    Text {
        id: heure
        text: Qt.formatDateTime(horloge.date, "HH:mm")
        color: Theme.texte
        font.family: Theme.policeTexte
        renderType: Text.NativeRendering
        font.weight: Font.Light
        font.pixelSize: 64
    }

    Text {
        anchors.top: heure.bottom
        text: {
            const t = horloge.date.toLocaleDateString(langue, "dddd d MMMM yyyy");
            return t.charAt(0).toUpperCase() + t.slice(1);
        }
        color: Theme.texteSecondaire
        font.family: Theme.policeTexte
        renderType: Text.NativeRendering
        font.pixelSize: 15
    }
}
