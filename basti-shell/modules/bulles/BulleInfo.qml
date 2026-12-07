import QtQuick
import Quickshell.Widgets
import qs.services

// Une information dans une bulle de savon : anneau de remplissage, icône, valeur, légende.
Item {
    id: racine

    property string icone: ""
    property string valeur: ""
    property string legende: ""
    property real part: -1              // anneau ; négatif : pas d'anneau
    property color teinte: Theme.primary
    property string genre: ""            // "heure", "calendrier", "lecture" et "energie" ont leur propre dessin
    property string image: ""            // pochette derrière le contenu
    property bool survol: false
    property bool reglable: false        // un bouton au bout de l'anneau : on le tire pour régler
    // arrondi au centième et sans animation : un anneau qui glisse à chaque relevé redessinerait en continu
    readonly property real affichee: Math.round(Math.max(0, Math.min(1, part)) * 100) / 100

    property real vitesseX: 0
    property real vitesseY: 0

    function secouer(force) {
        peau.secouer(force);
    }

    Membrane {
        id: peau
        anchors.centerIn: parent
        rayon: racine.width / 2
        vitesseX: racine.vitesseX
        vitesseY: racine.vitesseY
        survol: racine.survol
        teinte: racine.teinte
        part: racine.part >= 0 ? racine.affichee : -1
        reglable: racine.reglable ? 1 : 0
        reflet: racine.genre === "" ? 1 : 0     // sur un cadran ou un calendrier, il masquerait des chiffres
        // chaque bulle naît en tremblant
        Component.onCompleted: secouer(1)
    }

    Loader {
        active: racine.image !== ""
        anchors.fill: parent
        anchors.margins: 11
        sourceComponent: ClippingRectangle {
            radius: width / 2
            color: "transparent"

            Image {
                anchors.fill: parent
                source: racine.image
                sourceSize: Qt.size(360, 360)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: 0.42
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: racine.genre === "heure"
        sourceComponent: BulleHeure { survol: racine.survol }
    }
    Loader {
        anchors.fill: parent
        active: racine.genre === "calendrier"
        sourceComponent: BulleCalendrier {}
    }
    Loader {
        anchors.fill: parent
        active: racine.genre === "lecture"
        sourceComponent: Lecture {}
    }
    Loader {
        anchors.fill: parent
        active: racine.genre === "energie"
        sourceComponent: Energie {}
    }
    Loader {
        anchors.fill: parent
        active: racine.genre === "terminal"
        sourceComponent: BulleTerminal {}
    }

    Column {
        visible: racine.genre === ""
        anchors.centerIn: parent
        width: parent.width - 26

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: racine.icone
            color: racine.teinte
            font.family: Theme.policeIcones
            // une commande sans chiffre : son icône est le repère, elle prend la place
            font.pixelSize: Math.round(racine.width * (racine.valeur === "" ? 0.34 : 0.17))
        }
        Text {
            width: parent.width
            visible: racine.valeur !== ""
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: racine.valeur
            elide: Text.ElideRight
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Math.round(racine.width * 0.17)
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: racine.legende
            elide: Text.ElideRight
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Math.max(10, Math.round(racine.width * 0.105))
            renderType: Text.NativeRendering
        }
    }
}
