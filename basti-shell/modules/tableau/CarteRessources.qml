import QtQuick
import qs.services

Carte {
    id: racine

    property bool actif: false

    property real remplissage: 1
    readonly property real partMemoire: Mesures.memoire.total > 0 ? Mesures.memoire.pris / Mesures.memoire.total : 0
    property bool deplie: Parametres.valeur("tableau.detailsOuverts")

    function remplirJauges(delai) {
        remplir.stop();
        if (Theme.niveauAnim === 0) {
            remplissage = 1;
            return;
        }
        remplissage = 0;
        attente.duration = delai;
        remplir.start();
    }

    SequentialAnimation {
        id: remplir
        PauseAnimation { id: attente }
        NumberAnimation {
            target: racine
            property: "remplissage"
            to: 1
            duration: Theme.dureeLente * 1.6
            easing.type: Easing.OutCubic
        }
    }

    // inscrit auprès des mesures tant que la carte est regardée
    property bool inscrite: false
    function inscrire(oui) {
        if (oui === inscrite)
            return;
        inscrite = oui;
        Mesures.clients += oui ? 1 : -1;
    }

    onActifChanged: {
        if (actif)
            deplie = Parametres.valeur("tableau.detailsOuverts");
        inscrire(actif);
    }
    Component.onCompleted: inscrire(actif)
    Component.onDestruction: inscrire(false)

    Column {
        width: parent.width
        spacing: Theme.espaceMoyen

        Row {
            width: parent.width

            Jauge {
                width: parent.width / 3
                entree: racine.remplissage
                valeur: Mesures.prete ? Mesures.cpu : 0
                texte: Mesures.prete ? Math.round(Mesures.cpu * 100) + "%" : "…"
                icone: "memory"
                etiquette: "CPU"
                bulle: "cpu"
                couleur: Theme.primary
            }

            Jauge {
                width: parent.width / 3
                entree: racine.remplissage
                valeur: racine.partMemoire
                texte: Math.round(racine.partMemoire * 100) + "%"
                icone: "memory_alt"
                etiquette: "RAM"
                bulle: "memoire"
                couleur: Theme.secondary
            }

            Jauge {
                width: parent.width / 3
                entree: racine.remplissage
                valeur: Math.min(1, Mesures.temperature / 100)
                texte: Math.round(Mesures.temperature) + "°C"
                icone: "thermostat"
                etiquette: "Temp."
                bulle: "temperature"
                couleur: Mesures.temperature >= 85 ? Theme.error : Theme.tertiary
            }
        }

        Item {
            width: parent.width
            height: 24

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: (racine.deplie ? "expand_less" : "expand_more")
                color: zoneDetails.containsMouse ? Theme.primary : Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(22)
            }

            MouseArea {
                id: zoneDetails
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: racine.deplie = !racine.deplie
            }
        }

        DetailsSysteme {
            width: parent.width
            visible: racine.deplie
        }
    }
}
