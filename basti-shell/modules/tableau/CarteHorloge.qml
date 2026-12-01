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
    readonly property real jourPasse: (horloge.date.getHours() * 60 + horloge.date.getMinutes()) / 1440

    // numéro de semaine ISO : celle du jeudi de la semaine
    function semaine(d) {
        const jeudi = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7));
        return 1 + Math.floor((jeudi - Date.UTC(jeudi.getUTCFullYear(), 0, 1)) / 604800000);
    }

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

    Column {
        width: parent.width
        spacing: Theme.espaceMoyen

        Row {
            anchors.horizontalCenter: parent.horizontalCenter

            Repeater {
                id: chiffres
                model: 5

                ChiffreDefilant {
                    required property int index
                    valeur: racine.hhmm.charAt(index)
                    taille: Theme.px(84)
                    graisse: index < 2 ? Font.DemiBold : Font.Light
                    couleur: index < 2 ? Theme.texte : Theme.primary
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: {
                const t = horloge.date.toLocaleDateString(racine.langue, "dddd d MMMM");
                return t.charAt(0).toUpperCase() + t.slice(1);
            }
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(17)
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }

        // la journée qui avance, du matin au soir
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.5
            height: 5
            radius: height / 2
            color: Theme.surfaceContainerHighest

            Rectangle {
                width: Math.max(height, parent.width * racine.jourPasse)
                height: parent.height
                radius: height / 2
                color: Theme.primary
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: "Semaine " + racine.semaine(horloge.date) + " · " + horloge.date.getFullYear()
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(12)
            renderType: Text.NativeRendering
        }
    }
}
