import QtQuick
import qs.modules.tableau
import qs.services

// À poser dans un élément : au survol, un petit bouton dans son coin le sort en bulle, ou la range.
Item {
    id: racine

    property string type: ""
    readonly property bool posee: Flottants.bulles.indexOf(type) >= 0

    anchors.fill: parent
    z: 5
    visible: type !== "" && Parametres.valeur("bulles.boutons") && Flottants.permise(type)

    HoverHandler { id: survol }

    BoutonCarte {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 3      // en débordant, il était rogné par les panneaux défilants
        width: 22
        height: 22
        radius: 11
        taille: 13
        montre: survol.hovered
        enfonce: racine.posee
        icone: "bubble_chart"
        onClique: Flottants.basculerBulle(racine.type)
    }
}
