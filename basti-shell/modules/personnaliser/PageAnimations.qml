import QtQuick
import qs.services

Page {
    id: racine

    titre: "Animations"

    function rejouer() {
        demo.restart();
    }

    Connections {
        target: Theme

        function onNiveauAnimChanged() { Qt.callLater(racine.rejouer); }
        function onFacteurDureeChanged() { Qt.callLater(racine.rejouer); }
        function onChoixCourbeChanged() { Qt.callLater(racine.rejouer); }
    }

    Ligne {
        titre: "Niveau"
        description: "Aucune, douce, avec ressorts, ou tout le spectacle."
        pleine: true
        Segments {
            modele: [{ "v": "aucune", "t": "Aucune" }, { "v": "sobre", "t": "Sobre" }, { "v": "expressif", "t": "Expressif" }, { "v": "maximum", "t": "Maximum" }]
            valeur: Parametres.valeur("animations.niveau")
            onChoisi: v => Parametres.ecrire("animations.niveau", v)
        }
    }

    Ligne {
        titre: "Ouverture des panneaux"
        description: "Sans effet au niveau « Aucune »."
        pleine: true
        Segments {
            largeurMax: parent.width
            modele: [{ "v": "auto", "t": "Selon le niveau" }, { "v": "glisse", "t": "Glissement" }, { "v": "deplie", "t": "Dépliage" }, { "v": "morphing", "t": "Métamorphose" }, { "v": "fondu", "t": "Fondu" }, { "v": "zoom", "t": "Zoom" }]
            valeur: Parametres.valeur("animations.panneaux")
            onChoisi: v => Parametres.ecrire("animations.panneaux", v)
        }
    }

    Ligne {
        titre: "Arrivée des notifications"
        description: "La disparition suit le même style."
        pleine: true
        Segments {
            largeurMax: parent.width
            modele: [{ "v": "glisse", "t": "Glissement" }, { "v": "fondu", "t": "Fondu" }, { "v": "zoom", "t": "Zoom" }, { "v": "chute", "t": "Chute" }]
            valeur: Parametres.valeur("animations.notifications")
            onChoisi: v => Parametres.ecrire("animations.notifications", v)
        }
    }

    Ligne {
        titre: "Courbe des mouvements"
        description: "Façon dont les mouvements accélèrent et s'arrêtent."
        pleine: true
        Segments {
            largeurMax: parent.width
            modele: [{ "v": "auto", "t": "Selon le niveau" }, { "v": "douce", "t": "Douce" }, { "v": "ressort", "t": "Ressort" }, { "v": "rebond", "t": "Rebond" }, { "v": "nette", "t": "Nette" }]
            valeur: Parametres.valeur("animations.courbe")
            onChoisi: v => Parametres.ecrire("animations.courbe", v)
        }
    }

    Ligne {
        titre: "Lancement d'une appli"
        description: "Son logo surgit au centre de l'écran et s'efface."
        Interrupteur { valeur: Parametres.valeur("animations.lancement"); onBascule: v => Parametres.ecrire("animations.lancement", v) }
    }

    Ligne {
        titre: "Vitesse"
        description: "Multiplicateur des durées (0,5× = deux fois plus vite)."
        CurseurValeur { min: 0.5; max: 2; pas: 0.1; decimales: 1; suffixe: "×"; valeur: Parametres.valeur("animations.vitesse"); onChange: v => Parametres.ecrire("animations.vitesse", v) }
    }

    Ligne {
        titre: "Démonstration"
        description: "Rejoue à chaque changement ; cliquer pour relancer."
        pleine: true
        Rectangle {
            id: scene

            width: parent.width
            height: 96
            radius: Theme.rayonMoyen
            color: Theme.surfaceContainerHigh

            Rectangle {
                id: pastille

                x: 16
                width: 40
                height: 40
                radius: 20
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.primary
            }

            ParallelAnimation {
                id: demo

                function restart() {
                    stop();
                    pastille.x = 16;
                    pastille.width = 40;
                    pastille.height = 40;
                    pastille.radius = 20;
                    start();
                }

                NumberAnimation {
                    target: pastille; property: "x"; from: 16; to: scene.width - 16 - 70
                    duration: Theme.dureeLente * 1.6; easing.type: Theme.courbe; easing.overshoot: Theme.rebond
                }
                SequentialAnimation {
                    NumberAnimation { target: pastille; property: "width"; to: 70; duration: Theme.dureeNormale * 1.4; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
                    NumberAnimation { target: pastille; property: "width"; to: 70; duration: Theme.dureeNormale * 0.2 }
                }
                SequentialAnimation {
                    NumberAnimation { target: pastille; property: "height"; to: 56; duration: Theme.dureeNormale * 1.4; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: racine.rejouer()
            }
        }
    }
}
