import QtQuick
import qs.modules.bulles
import qs.services

Rectangle {
    id: racine

    default property alias contenu: interieur.data
    property int marge: Theme.espaceGrand
    // 0 -> 1 : arrivée en cascade à l'ouverture du tableau
    property real entree: 1
    readonly property bool survol: pointeur.hovered
    property string bulle: ""           // type de bulle que la carte peut devenir

    implicitHeight: interieur.childrenRect.height + 2 * marge
    radius: Theme.rayonMoyen
    color: Theme.surfaceContainer
    opacity: Math.min(1, entree)
    transform: Translate { y: (racine.entree - 1) * (Theme.barreEnBas ? -18 : 18) }

    // rang : position de la carte dans la cascade ; delai : attente avant la première carte (ms)
    function jouer(rang, delai) {
        animEntree.stop();
        if (Theme.niveauAnim < 2) {
            entree = 1;
            return;
        }
        entree = 0;
        pause.duration = delai + rang * 40 * Theme.facteurDuree;
        animEntree.start();
    }

    SequentialAnimation {
        id: animEntree
        PauseAnimation { id: pause }
        NumberAnimation {
            target: racine; property: "entree"; to: 1
            duration: Theme.dureeNormale
            easing.type: Theme.courbe
            easing.overshoot: Theme.rebond
        }
    }

    HoverHandler {
        id: pointeur
    }

    // profondeur au survol (niveau 3) : légère échelle et ombre douce
    scale: Theme.niveauAnim >= 3 && survol ? 1.01 : 1

    Behavior on scale {
        NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
    }

    Rectangle {
        z: -1
        x: -2
        y: 2
        width: parent.width + 4
        height: parent.height + 4
        radius: parent.radius + 2
        color: "black"
        opacity: Theme.niveauAnim >= 3 && racine.survol ? 0.28 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    PastilleBulle { type: racine.bulle }

    Item {
        id: interieur
        x: parent.marge
        y: parent.marge
        width: parent.width - 2 * parent.marge
        height: childrenRect.height
    }
}
