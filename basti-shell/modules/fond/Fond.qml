import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Fond d'écran dessiné par le shell (plasmashell ne tourne pas sous basti-shell).
PanelWindow {
    id: racine

    property string chemin: FondAnime.image
    readonly property string imageBase: FondAnime.imageBase
    // la vidéo occupe la couche de fond : cette fenêtre passe au-dessus, transparente, pour garder les icônes
    readonly property bool surVideo: FondAnime.enLecture && screen && screen.name === ecranPrincipal
    property string dernierFond: ""

    // false tant que plasmashell dessine encore le bureau (icônes) : sinon ce fond les cacherait
    visible: Parametres.valeur("fond.parLeShell") !== false
    readonly property string ecranPrincipal: Quickshell.screens.length > 0 ? Quickshell.screens[0].name : ""
    readonly property bool afficherIcones: visible && screen && screen.name === ecranPrincipal && Parametres.valeur("fond.iconesBureau") !== false
    readonly property size tailleDecodage: screen
        ? Qt.size(Math.max(1, Math.round(screen.width * screen.devicePixelRatio)), Math.max(1, Math.round(screen.height * screen.devicePixelRatio)))
        : Qt.size(1920, 1080)

    WlrLayershell.layer: surVideo ? WlrLayer.Bottom : WlrLayer.Background
    BackgroundEffect.blurRegion: Region {}
    WlrLayershell.namespace: "desktop"    // nom reconnu par KWin : reste visible en « montrer le bureau »
    WlrLayershell.keyboardFocus: afficherIcones ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    surfaceFormat.opaque: false    // fixé à la création : sans canal alpha, la vidéo resterait cachée par du noir
    color: surVideo ? "transparent" : Theme.surface

    // dégradé de repli si l'image du fond est introuvable ou corrompue (évite l'écran noir)
    Rectangle {
        anchors.fill: parent
        visible: image.status !== Image.Ready && !racine.surVideo
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.surface }
            GradientStop { position: 1.0; color: Theme.surfaceContainerHigh }
        }
    }

    // fondu enchaîné : ancienne n'est chargée que pendant la transition puis libérée (évite une 2e texture 3K en RAM)
    Image {
        id: ancienne
        anchors.fill: parent
        visible: source.toString() !== "" && !racine.surVideo
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: racine.tailleDecodage
    }

    Image {
        id: image
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: racine.tailleDecodage
        source: racine.visible && !racine.surVideo ? Etat.urlFichier(racine.chemin) : ""   // libérée sous la vidéo
        opacity: status === Image.Ready ? 1 : 0
        visible: !racine.surVideo

        onStatusChanged: if (status === Image.Ready) apparition.restart()

        NumberAnimation on opacity {
            id: apparition
            running: false
            from: 0
            to: 1
            duration: Theme.dureeLente * 1.5
            easing.type: Theme.courbeDouce
            onFinished: {
                racine.dernierFond = image.source.toString();
                ancienne.source = "";
            }
        }
    }

    onCheminChanged: {
        if (dernierFond !== "")
            ancienne.source = dernierFond;
    }

    // la palette suit l'image de base seule : brancher ou débrancher ne recolore pas le bureau
    onImageBaseChanged: {
        if (screen === Quickshell.screens[0] && Parametres.valeur("couleurs.source") !== "fixe")
            Etat.regenererPalette(imageBase);
    }

    // icônes de ~/Desktop chargées uniquement sur l'écran principal visible (0 inotifywait sur écrans secondaires)
    // Loader de QtQuick : BureauIcones est un Item, il lui faut un parent visuel (LazyLoader n'en donne pas)
    Loader {
        anchors.fill: parent
        active: racine.afficherIcones
        sourceComponent: BureauIcones {
            ecran: racine.screen
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: !racine.afficherIcones
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                Etat.ouvrirPersonnaliser();
            else
                Etat.fermer();
        }
    }
}
