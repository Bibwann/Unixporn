import QtQuick
import qs.services

// Onde qui part du point de clic (niveau d'animation maximum seulement).
Item {
    id: racine
    anchors.fill: parent
    clip: true
    property color couleur: Theme.texte

    function declencher(px, py) {
        if (Theme.niveauAnim < 3)
            return;
        onde.x = px;
        onde.y = py;
        anim.restart();
    }

    Rectangle {
        id: onde
        width: 0
        height: width
        radius: width / 2
        color: racine.couleur
        opacity: 0
        transform: Translate { x: -onde.width / 2; y: -onde.height / 2 }
    }

    ParallelAnimation {
        id: anim
        NumberAnimation { target: onde; property: "width"; from: 0; to: Math.max(racine.width, racine.height) * 2; duration: Theme.dureeLente; easing.type: Theme.courbeDouce }
        SequentialAnimation {
            NumberAnimation { target: onde; property: "opacity"; from: 0.22; to: 0.22; duration: 1 }
            NumberAnimation { target: onde; property: "opacity"; to: 0; duration: Theme.dureeLente; easing.type: Theme.courbeDouce }
        }
    }
}
