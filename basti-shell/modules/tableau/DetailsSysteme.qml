import QtQuick
import qs.modules.bulles
import qs.services

// Détails sous les jauges : cœurs, mémoire, disque, applis les plus gourmandes. Valeurs lues par services/Mesures.qml.
Column {
    id: racine

    spacing: 14

    property bool inscrit: false
    function inscrire(oui) {
        if (oui === inscrit)
            return;
        inscrit = oui;
        Mesures.curieux += oui ? 1 : -1;
    }
    onVisibleChanged: inscrire(visible)
    Component.onCompleted: inscrire(visible)
    Component.onDestruction: inscrire(false)

    function duree(s) {
        const j = Math.floor(s / 86400);
        const h = Math.floor(s % 86400 / 3600);
        const m = Math.floor(s % 3600 / 60);
        return (j > 0 ? j + " j " : "") + h + " h " + String(m).padStart(2, "0");
    }

    // une barre par cœur
    Row {
        width: parent.width
        height: 34
        spacing: 3

        Repeater {
            model: Mesures.coeurs.length

            Rectangle {
                required property int index
                readonly property real charge: Mesures.coeurs[index] ?? 0

                width: (parent.width - (Mesures.coeurs.length - 1) * 3) / Mesures.coeurs.length
                height: parent.height
                radius: width / 2
                color: Theme.surfaceContainerHighest

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(width, parent.height * parent.charge)
                    radius: width / 2
                    color: parent.charge > 0.85 ? Theme.error : Theme.primary
                }
            }
        }
    }

    Mesure {
        width: parent.width
        nom: "Mémoire" + (Mesures.memoire.echange > 524288 ? "  (+ " + Mesures.gio(Mesures.memoire.echange) + " Gio en swap)" : "")
        valeur: Mesures.gio(Mesures.memoire.pris) + " / " + Mesures.gio(Mesures.memoire.total) + " Gio"
        part: Mesures.memoire.total > 0 ? Mesures.memoire.pris / Mesures.memoire.total : 0
        couleur: Theme.secondary
    }

    Mesure {
        width: parent.width
        nom: "Disque"
        valeur: Mesures.gio(Mesures.stockage.total - Mesures.stockage.pris) + " Gio libres"
        part: Mesures.stockage.total > 0 ? Mesures.stockage.pris / Mesures.stockage.total : 0
        couleur: Theme.tertiary
    }

    Item {
        width: parent.width
        height: 22

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Disque et appli gourmande en bulles"
            color: Theme.outline
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(10)
            renderType: Text.NativeRendering
        }
        Row {
            anchors.right: parent.right
            spacing: 6
            Repeater {
                model: [{ "t": "disque", "i": "hard_drive" }, { "t": "gourmande", "i": "apps" }]
                BoutonCarte {
                    required property var modelData
                    width: 22
                    height: 22
                    radius: 11
                    taille: 13
                    montre: true
                    enfonce: Flottants.bulles.indexOf(modelData.t) >= 0
                    icone: modelData.i
                    onClique: Flottants.basculerBulle(modelData.t)
                }
            }
        }
    }

    Text {
        visible: Mesures.gourmandes.length > 0
        textFormat: Text.PlainText
        text: "Les plus gourmandes"
        color: Theme.texteSecondaire
        font.family: Theme.policeTexte
        font.pixelSize: Theme.px(11)
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Repeater {
        model: Mesures.gourmandes

        Mesure {
            required property var modelData

            width: racine.width
            nom: modelData.nom
            valeur: Mesures.gio(modelData.kio) + " Gio"
            part: Mesures.gourmandes.length > 0 ? modelData.kio / Mesures.gourmandes[0].kio : 0
        }
    }

    Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        visible: Mesures.allumage > 0
        textFormat: Text.PlainText
        text: "Allumé depuis " + racine.duree(Mesures.allumage)
        color: Theme.outline
        font.family: Theme.policeTexte
        font.pixelSize: Theme.px(11)
        renderType: Text.NativeRendering
    }
}
