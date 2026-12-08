import QtQuick
import QtQuick.Effects

// Une carte du carrousel : l'aperçu animé d'un style, dessiné à la taille d'un vrai écran (1600 × 1000) puis réduit.
Item {
    id: carte

    required property string style
    property bool actif: false
    property bool enAvant: false
    property int decalage: 0           // rang par rapport à la carte au centre
    property real largeur: 900
    property string fondDefaut: ""
    property var reglages: ({})

    signal choisie

    width: largeur
    height: largeur / 1.6
    anchors.verticalCenter: parent.verticalCenter
    x: (parent.width - width) / 2 + decalage * largeur * 0.74
    z: enAvant ? 2 : 1 - Math.abs(decalage)
    scale: enAvant ? 1 : 0.8
    opacity: Math.abs(decalage) > 1 ? 0 : enAvant ? 1 : 0.45
    visible: opacity > 0

    Behavior on x { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 300 } }

    // ombre portée
    RectangularShadow {
        anchors.fill: ecran
        radius: ecran.radius
        blur: 60
        spread: 0
        color: "#a0000000"
        offset.y: 18
    }

    Rectangle {
        id: ecran
        anchors.fill: parent
        radius: 18
        color: "black"
        clip: true
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: masque
        }

        Loader {
            id: apercu
            width: 1600
            height: 1000
            scale: carte.width / 1600
            transformOrigin: Item.TopLeft
            source: "Apercu" + ({ bastishell: "BastiShell", fedora: "Fedora", windows: "Windows", macos: "MacOS" }[carte.style] ?? "Inconnu") + ".qml"
            onLoaded: {
                item.anime = Qt.binding(() => carte.enAvant);
                item.fond = Qt.binding(() => carte.reglages.fond || carte.fondDefaut);
                item.reglages = Qt.binding(() => carte.reglages);
            }
        }
    }

    Rectangle {
        id: masque
        anchors.fill: ecran
        radius: ecran.radius
        visible: false
        layer.enabled: true
    }

    // liseré : blanc sur la carte au centre
    Rectangle {
        anchors.fill: ecran
        radius: ecran.radius
        color: "transparent"
        border.width: carte.enAvant ? 2 : 1
        border.color: carte.enAvant ? "#e6ffffff" : "#40ffffff"
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: carte.choisie()
    }
}
