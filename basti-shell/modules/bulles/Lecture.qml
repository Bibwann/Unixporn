import QtQuick
import qs.services

// Le lecteur d'un coup d'œil : pause en grand, les flèches de part et d'autre, et une onde qui danse tant que ça
// joue ; sa partie colorée est l'avancement du morceau.
Item {
    id: racine

    readonly property var lecteur: Catalogue.lecteur
    readonly property bool joue: lecteur?.isPlaying ?? false
    readonly property real avancee: lecteur && lecteur.length > 0 ? Math.min(1, Catalogue.positionDe(lecteur) / lecteur.length) : 0
    // ne rien animer quand personne ne regarde
    readonly property bool danse: joue && Theme.niveauAnim > 0 && !Kwin.verrouille
        && ((Flottants.reglages["lecture"]?.dessus ?? false) || !Kwin.bureauCouvert || Kwin.bureauAffiche || Kwin.apercu)
    property int temps: 0

    // par petits sauts : lisser les barres redessine à chaque image et coûte six fois plus
    Timer {
        interval: 200
        repeat: true
        running: racine.danse
        onTriggered: racine.temps++
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: racine.height * 0.42 - height / 2
        spacing: racine.width * 0.035

        BoutonBulle {
            anchors.verticalCenter: parent.verticalCenter
            width: racine.width * 0.19
            nu: true
            icone: "skip_previous"
            actif: racine.lecteur?.canGoPrevious ?? false
            onClique: racine.lecteur.previous()
        }
        BoutonBulle {
            width: racine.width * 0.38
            nu: true
            icone: racine.joue ? "pause" : "play_arrow"
            actif: racine.lecteur?.canTogglePlaying ?? false
            onClique: racine.lecteur.togglePlaying()
        }
        BoutonBulle {
            anchors.verticalCenter: parent.verticalCenter
            width: racine.width * 0.19
            nu: true
            icone: "skip_next"
            actif: racine.lecteur?.canGoNext ?? false
            onClique: racine.lecteur.next()
        }
    }

    Row {
        id: onde
        readonly property int traits: 15
        anchors.horizontalCenter: parent.horizontalCenter
        y: racine.height * 0.73 - height / 2
        height: racine.height * 0.17
        spacing: racine.width * 0.018

        Repeater {
            model: onde.traits

            Rectangle {
                required property int index
                // deux sinus de périodes différentes : un mouvement qui ne se répète pas à l'œil
                readonly property real elan: racine.joue
                    ? 0.5 + 0.32 * Math.sin(racine.temps * 0.9 + index * 0.75) + 0.18 * Math.sin(racine.temps * 0.53 - index * 1.9) : 0
                anchors.verticalCenter: parent.verticalCenter
                width: racine.width * 0.03
                height: width + (onde.height - width) * Math.max(0, Math.min(1, elan))
                radius: width / 2
                color: (index + 0.5) / onde.traits <= racine.avancee ? Theme.primary : Qt.alpha(Theme.texte, 0.25)
            }
        }
    }
}
