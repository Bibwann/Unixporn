import QtQuick
import QtMultimedia
import org.kde.plasma.plasmoid

// Fond de l'écran de verrouillage : la copie ré-encodée par bridge/fond-verrou.sh, muette, sur l'image fixe.
WallpaperItem {
    id: racine

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    Image {
        anchors.fill: parent
        source: racine.configuration.Image
        fillMode: Image.PreserveAspectCrop
    }

    MediaPlayer {
        id: lecteur
        source: racine.configuration.Video
        videoOutput: sortie
        loops: MediaPlayer.Infinite
        Component.onCompleted: play()
    }

    VideoOutput {
        id: sortie
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        visible: lecteur.position > 0
    }

    // personne ne regarde un écran verrouillé longtemps : la dernière image reste, le décodage s'arrête
    Timer {
        interval: 5 * 60 * 1000
        running: true
        onTriggered: lecteur.pause()
    }
}
