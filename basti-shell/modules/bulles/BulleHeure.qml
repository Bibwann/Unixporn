import QtQuick
import qs.services

// Cadran dans la bulle : les aiguilles avancent d'un ressort à chaque minute. La trotteuse n'apparaît qu'au
// survol, pour que rien ne se redessine quand personne ne regarde.
Item {
    id: racine

    property bool survol: false
    readonly property date maintenant: Catalogue.maintenant
    readonly property real rayon: width / 2
    readonly property string polices: Theme.policeTexte

    // graduations
    Repeater {
        model: 60

        Item {
            required property int index
            readonly property bool heure: index % 5 === 0

            visible: heure || racine.width >= 120
            anchors.fill: parent
            rotation: index * 6

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 7
                width: parent.heure ? Math.max(2, racine.width * 0.018) : 1
                height: parent.heure ? racine.width * (parent.index % 15 === 0 ? 0.075 : 0.05) : racine.width * 0.022
                radius: width / 2
                antialiasing: true
                color: parent.heure ? Qt.alpha(Theme.texte, parent.index % 15 === 0 ? 0.9 : 0.6) : Qt.alpha(Theme.texte, 0.22)
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: racine.height * 0.25
        textFormat: Text.PlainText
        text: Qt.locale("fr_FR").toString(racine.maintenant, "ddd d").toUpperCase()
        color: Theme.primary
        font.family: racine.polices
        font.pixelSize: Math.max(9, Math.round(racine.width * 0.075))
        font.letterSpacing: 1
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: racine.height * 0.64
        textFormat: Text.PlainText
        text: Qt.formatDateTime(racine.maintenant, "HH:mm")
        color: Theme.texte
        font.family: racine.polices
        font.pixelSize: Math.max(11, Math.round(racine.width * 0.12))
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    component Aiguille: Item {
        property real longueur: 0.5
        property real epaisseur: 4
        property color teinte: Theme.texte

        anchors.fill: parent

        Rectangle {
            x: parent.width / 2 - width / 2
            y: parent.height / 2 - height + width
            width: parent.epaisseur
            height: racine.rayon * parent.longueur + width
            radius: width / 2
            antialiasing: true
            color: parent.teinte
        }
    }

    Aiguille {
        longueur: 0.44
        epaisseur: Math.max(3, racine.width * 0.036)
        rotation: (racine.maintenant.getHours() % 12) * 30 + racine.maintenant.getMinutes() * 0.5

        Behavior on rotation {
            enabled: Theme.niveauAnim > 0
            RotationAnimation { direction: RotationAnimation.Clockwise; duration: 500; easing.type: Easing.OutBack }
        }
    }
    Aiguille {
        longueur: 0.68
        epaisseur: Math.max(2, racine.width * 0.024)
        teinte: Theme.primary
        rotation: racine.maintenant.getMinutes() * 6

        Behavior on rotation {
            enabled: Theme.niveauAnim > 0
            RotationAnimation { direction: RotationAnimation.Clockwise; duration: 500; easing.type: Easing.OutBack }
        }
    }
    Aiguille {
        id: trotteuse
        longueur: 0.74
        epaisseur: 1.5
        teinte: Theme.tertiary
        opacity: racine.survol ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale }
        }

        NumberAnimation {
            id: tour
            target: trotteuse
            property: "rotation"
            duration: 60000
            loops: Animation.Infinite
        }
        Connections {
            target: racine
            function onSurvolChanged() {
                if (!racine.survol) {
                    tour.stop();
                    return;
                }
                const d = new Date();
                const depart = (d.getSeconds() + d.getMilliseconds() / 1000) * 6;
                tour.from = depart;
                tour.to = depart + 360;
                tour.start();
            }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.max(7, racine.width * 0.065)
        height: width
        radius: width / 2
        antialiasing: true
        color: Theme.primary
        border.width: 2
        border.color: Theme.texte
    }
}
