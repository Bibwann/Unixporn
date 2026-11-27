import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.services

// Fond d'écran dessiné par le shell (plasmashell ne tourne pas sous basti-shell).
PanelWindow {
    id: racine

    property string chemin: Parametres.valeur("fond.actuel") || (Quickshell.env("HOME") + "/Pictures/Wallpapers/outer-wilds.jpg")

    // false tant que plasmashell dessine encore le bureau (icônes) : sinon ce fond les cacherait
    visible: Parametres.valeur("fond.parLeShell") !== false

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "basti-fond"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "black"

    // fondu enchaîné quand le fond change : l'ancienne image reste dessous le temps du fondu
    Image {
        id: ancienne
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(racine.width * racine.screen.devicePixelRatio, racine.height * racine.screen.devicePixelRatio)
    }

    Image {
        id: image
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: ancienne.sourceSize
        source: "file://" + racine.chemin
        opacity: status === Image.Ready ? 1 : 0

        onStatusChanged: if (status === Image.Ready) apparition.restart()

        NumberAnimation on opacity {
            id: apparition
            running: false
            from: 0
            to: 1
            duration: Theme.dureeLente * 1.5
            easing.type: Theme.courbeDouce
            onFinished: ancienne.source = image.source
        }
    }

    // fond changé : la palette du shell et des fenêtres KDE est recalculée d'après la nouvelle image
    // (une seule fois, par la fenêtre du premier écran)
    onCheminChanged: if (screen === Quickshell.screens[0] && Parametres.valeur("couleurs.source") !== "fixe") palette.running = true

    Process {
        id: palette
        command: [Quickshell.shellDir + "/bridge/couleurs.sh", racine.chemin]
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                Etat.ouvrirPersonnaliser();
            else
                Etat.fermer();
        }
    }
}
