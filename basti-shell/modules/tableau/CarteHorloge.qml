import QtQuick
import Quickshell
import qs.services

Carte {
    id: racine

    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }

    readonly property var langue: Qt.locale("fr_FR")
    readonly property string hhmm: Qt.formatDateTime(horloge.date, "HH:mm")

    function rejouerChiffres(delai) {
        attenteChiffres.interval = Math.max(1, delai);
        attenteChiffres.restart();
    }

    Timer {
        id: attenteChiffres
        onTriggered: racine.lancerChiffres()
    }

    function lancerChiffres() {
        for (let i = 0; i < chiffres.count; i++) {
            const c = chiffres.itemAt(i);
            if (c)
                c.jouer(c.valeur === "0" ? "9" : String(Number(c.valeur) - 1));
        }
    }

    Row {
        id: heure

        Repeater {
            id: chiffres
            model: 5

            ChiffreDefilant {
                required property int index
                valeur: racine.hhmm.charAt(index)
            }
        }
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
        font.pixelSize: Theme.px(15)
    }
}
