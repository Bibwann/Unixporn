import QtQuick
import qs.services

// Micro-bulles semées derrière ce qui bouge. Réserve fixe : chacune naît, monte en s'effaçant, puis attend
// d'être réutilisée ; sans mouvement, aucune animation ne tourne.
Item {
    id: racine

    readonly property int reserve: 28
    property int suivante: 0

    function semer(x, y, force) {
        if (!Theme.bullesSavon)
            return;
        const b = bulles.itemAt(suivante);
        suivante = (suivante + 1) % reserve;
        b?.naitre(x, y, force ?? 1);
    }

    // gerbe tout autour d'un cercle : apparition et éclatement
    function gerbe(x, y, rayon) {
        for (let i = 0; i < 14; i++) {
            const angle = i / 14 * 2 * Math.PI;
            semer(x + Math.cos(angle) * rayon, y + Math.sin(angle) * rayon, 1.6);
        }
    }

    Repeater {
        id: bulles
        model: racine.reserve

        Rectangle {
            id: micro

            property real departX: 0
            property real departY: 0
            property real derive: 0
            property real monte: 0
            property real age: 0

            function naitre(x, y, force) {
                width = (3 + Math.random() * 7) * Math.min(1.4, force);
                departX = x + (Math.random() - 0.5) * 14;
                departY = y + (Math.random() - 0.5) * 14;
                derive = (Math.random() - 0.5) * 34 * force;
                monte = (14 + Math.random() * 30) * force;
                vie.restart();
            }

            height: width
            radius: width / 2
            x: departX + derive * age - width / 2
            y: departY - monte * age - height / 2
            visible: vie.running
            opacity: Math.min(1, age * 5) * (1 - age)
            scale: 0.5 + age * 0.7
            antialiasing: true
            color: Qt.alpha(Theme.primary, 0.16)
            border.width: 1
            border.color: Qt.alpha(Qt.tint(Theme.primary, Qt.alpha("white", 0.45)), 0.9)

            NumberAnimation {
                id: vie
                target: micro
                property: "age"
                from: 0
                to: 1
                duration: 620 + Math.random() * 380
                easing.type: Easing.OutSine
            }
        }
    }
}
