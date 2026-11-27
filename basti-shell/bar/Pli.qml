import QtQuick
import qs.services

// Zone de la barre qui se déplie/replie (largeur + fondu) sans faire sauter ses voisines.
Item {
    id: racine

    default property alias data: boite.data
    property bool montre: true
    property real marge: 0
    property real facteur: montre ? 1 : 0

    Behavior on facteur {
        NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
    }

    width: (boite.childrenRect.width + marge) * facteur
    height: parent ? parent.height : Theme.hauteurBarre
    opacity: facteur
    visible: facteur > 0.001
    clip: true

    Item {
        id: boite
        x: racine.marge / 2
        width: childrenRect.width
        height: parent.height
    }
}
