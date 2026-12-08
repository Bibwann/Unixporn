import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

// Aperçu de basti-shell tiré de ses vrais réglages (~/.config/basti-shell/reglages.json, lu sans y écrire) :
// fond (vidéo Wallpaper Engine ou image), barre et applis épinglées, palette, zone de notification.
Item {
    id: bureau

    property bool anime: false
    property string fond: ""          // inutilisé : basti-shell a son propre fond
    property var reglages: ({})

    property var r: ({})              // réglages de basti-shell
    property var p: ({})              // palette matugen
    property string video: ""
    readonly property string home: Quickshell.env("HOME")
    readonly property string workshop: home + "/.local/share/Steam/steamapps/workshop/content/431960/"
    readonly property string idVideo: (r.fond?.secteur ?? "").startsWith("video:") ? r.fond.secteur.slice(6) : ""

    // échelle : l'aperçu fait 1600 px de large, l'écran réel est plus large
    readonly property real k: 1600 / (Quickshell.screens[0]?.width ?? 1600)
    readonly property real hBarre: (r.barre?.hauteur ?? 40) * k
    readonly property bool enBas: r.barre?.position === "bas"
    readonly property var epingles: r.barre?.epingles ?? []

    readonly property color primaire: p.primary ?? "#8bd5bd"
    readonly property color surface: p.surface ?? "#0f1512"
    readonly property color conteneur: p.surface_container ?? "#1b211e"
    readonly property color texte: p.on_surface ?? "#dee4e0"
    readonly property color texteVariante: p.on_surface_variant ?? "#bfc9c3"
    readonly property string symboles: "Material Symbols Rounded"

    property real fenetre: 0
    property int bureauActif: 0

    FileView {
        path: bureau.home + "/.config/basti-shell/reglages.json"
        onLoaded: { try { bureau.r = JSON.parse(text()); } catch (e) {} }
    }
    FileView {
        path: bureau.home + "/.local/state/basti-shell/couleurs.json"
        onLoaded: { try { bureau.p = JSON.parse(text()); } catch (e) {} }
    }
    FileView {   // nom du fichier vidéo dans le projet Wallpaper Engine
        path: bureau.idVideo ? bureau.workshop + bureau.idVideo + "/project.json" : ""
        onLoaded: {
            try { bureau.video = bureau.workshop + bureau.idVideo + "/" + JSON.parse(text()).file; } catch (e) {}
        }
    }

    readonly property var sortie: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [bureau.sortie] }
    readonly property bool muet: sortie?.audio?.muted ?? false
    readonly property var batterie: UPower.displayDevice

    // fond : image de repli, vidéo par-dessus quand l'aperçu est au centre
    Image {
        anchors.fill: parent
        source: bureau.r.fond?.actuel ? "file://" + bureau.r.fond.actuel : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1600
        asynchronous: true
    }
    VideoOutput {
        id: sortieVideo
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        visible: lecteur.playbackState === MediaPlayer.PlayingState
    }
    MediaPlayer {
        id: lecteur
        source: bureau.video ? "file://" + bureau.video : ""
        videoOutput: sortieVideo
        audioOutput: null
        loops: MediaPlayer.Infinite
        Component.onCompleted: if (bureau.anime && source != "") play()
    }
    onAnimeChanged: anime ? lecteur.play() : lecteur.pause()
    onVideoChanged: if (anime) lecteur.play()

    // fenêtres, sur deux bureaux
    Item {
        anchors.fill: parent
        anchors.topMargin: bureau.enBas ? 0 : bureau.hBarre
        anchors.bottomMargin: bureau.enBas ? bureau.hBarre : 0
        clip: true
        Item {
            width: parent.width; height: parent.height
            x: bureau.bureauActif === 0 ? 0 : -width
            Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
            FausseFenetre {
                x: 150; y: 110; width: 780; height: 500
                titre: "basti-term"
                terminal: true
                rayon: 12
                apparition: bureau.fenetre
            }
        }
    }

    // barre : opaque, collée, aux couleurs du fond
    Rectangle {
        id: barre
        width: parent.width
        height: bureau.hBarre
        y: bureau.enBas ? parent.height - height : 0
        color: bureau.surface

        Row {
            x: 12 * bureau.k
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14 * bureau.k

            Text { text: "deployed_code"; font.family: bureau.symboles; font.pixelSize: 22 * bureau.k; color: bureau.primaire; anchors.verticalCenter: parent.verticalCenter }

            Row {   // bureaux : pilule pour le bureau courant, points pour les autres, « + »
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8 * bureau.k
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: (index === bureau.bureauActif ? 30 : 9) * bureau.k; height: 9 * bureau.k; radius: height / 2
                        color: index === bureau.bureauActif ? bureau.primaire : Qt.alpha(bureau.texte, 0.3)
                        Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
                    }
                }
                Text { text: "add"; font.family: bureau.symboles; font.pixelSize: 15 * bureau.k; color: Qt.alpha(bureau.texte, 0.4); anchors.verticalCenter: parent.verticalCenter }
            }

            Repeater {   // applis épinglées
                model: bureau.epingles
                Item {
                    required property string modelData
                    width: 30 * bureau.k; height: bureau.hBarre
                    readonly property var entree: DesktopEntries.byId(modelData)
                    Image {
                        anchors.centerIn: parent
                        width: 24 * bureau.k; height: width
                        sourceSize: Qt.size(48, 48)
                        source: Quickshell.iconPath(parent.entree?.icon ?? modelData, true)
                    }
                    Rectangle {   // trait de l'appli ouverte (le terminal de l'animation)
                        visible: /term/i.test(modelData) && bureau.fenetre > 0.5 && bureau.bureauActif === 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3 * bureau.k
                        width: 16 * bureau.k; height: 3 * bureau.k; radius: height / 2
                        color: bureau.primaire
                    }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: Qt.formatTime(new Date(), "HH:mm")
            color: bureau.texte
            font.pixelSize: 15 * bureau.k
            font.weight: Font.Bold
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 8 * bureau.k
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14 * bureau.k

            Repeater {   // vraie zone de notification
                model: SystemTray.items
                Image {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18 * bureau.k; height: width
                    sourceSize: Qt.size(36, 36)
                    source: modelData.icon
                }
            }
            Text { text: "lock"; font.family: bureau.symboles; font.pixelSize: 19 * bureau.k; color: bureau.texte; anchors.verticalCenter: parent.verticalCenter }
            Rectangle {   // pilule réseau, son, batterie
                anchors.verticalCenter: parent.verticalCenter
                width: pilule.implicitWidth + 22 * bureau.k
                height: 28 * bureau.k
                radius: height / 2
                color: bureau.conteneur
                Row {
                    id: pilule
                    anchors.centerIn: parent
                    spacing: 9 * bureau.k
                    Rectangle { width: 6 * bureau.k; height: width; radius: width / 2; color: bureau.primaire; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "wifi"; font.family: bureau.symboles; font.pixelSize: 17 * bureau.k; color: bureau.texte; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: bureau.muet ? "volume_off" : "volume_up"; font.family: bureau.symboles; font.pixelSize: 17 * bureau.k; color: bureau.texte; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        visible: bureau.batterie?.isLaptopBattery ?? false
                        text: Math.round((bureau.batterie?.percentage ?? 0) * 100) + " %"
                        color: bureau.texte
                        font.pixelSize: 12 * bureau.k
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
    }

    SequentialAnimation {
        running: bureau.anime
        loops: Animation.Infinite
        onStopped: { bureau.fenetre = 1; bureau.bureauActif = 0; }

        PropertyAction { target: bureau; property: "fenetre"; value: 0 }
        PauseAnimation { duration: 700 }
        NumberAnimation { target: bureau; property: "fenetre"; to: 1; duration: 320; easing.type: Easing.OutBack }
        PauseAnimation { duration: 2200 }
        PropertyAction { target: bureau; property: "bureauActif"; value: 1 }
        PauseAnimation { duration: 1800 }
        PropertyAction { target: bureau; property: "bureauActif"; value: 0 }
        PauseAnimation { duration: 1600 }
        NumberAnimation { target: bureau; property: "fenetre"; to: 0; duration: 220; easing.type: Easing.InCubic }
    }
    Component.onCompleted: fenetre = 1
}
