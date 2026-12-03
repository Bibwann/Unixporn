pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Qui écoute ou regarde, en ce moment : micro et partage d'écran vus par PipeWire, caméra par l'ouverture de
// /dev/video* (les navigateurs la prennent sans passer par PipeWire). Rien n'est relu à intervalle régulier.
Singleton {
    id: racine

    readonly property bool actif: Parametres.valeur("barre.indConfidentialite")
    readonly property var liens: actif ? Pipewire.linkGroups.values.filter(l => l.source && l.target && l.target.isStream) : []

    function est(noeud, genre) {
        return (noeud.type & genre) === genre;
    }
    function appli(noeud) {
        const p = noeud.properties ?? {};
        return p["application.name"] || noeud.description || noeud.name || "une application";
    }
    function sansDoublon(l) {
        return l.filter((nom, i) => l.indexOf(nom) === i);
    }

    // le moniteur d'une sortie (vumètres) n'est pas le micro : la source doit être une entrée de son
    readonly property var micro: sansDoublon(liens.filter(l => est(l.source, PwNodeType.AudioSource) && est(l.target, PwNodeType.AudioInStream))
        .map(l => appli(l.target)))
    readonly property var videos: liens.filter(l => est(l.target, PwNodeType.Video))
    readonly property var ecran: sansDoublon(videos.filter(l => !/v4l2|libcamera/.test(l.source.name)).map(l => appli(l.target)))
    readonly property bool camera: actif && (ouvertures > 0 || videos.some(l => /v4l2|libcamera/.test(l.source.name)))

    PwObjectTracker {
        objects: racine.liens.map(l => l.target)
    }

    property int ouvertures: 0

    // une sonde ouvre et referme aussitôt : le témoin n'apparaît que si ça dure
    readonly property bool cameraConfirmee: camera && stable
    property bool stable: false
    onCameraChanged: {
        stable = false;
        if (camera)
            attente.restart();
    }
    Timer {
        id: attente
        interval: 1000
        onTriggered: racine.stable = true
    }

    Process {
        running: racine.actif
        command: ["sh", "-c", "set -- /dev/video*; [ -e \"$1\" ] && exec setpriv --pdeathsig TERM -- inotifywait -m -q -e open -e close --format %e \"$@\""]
        onRunningChanged: if (!running) racine.ouvertures = 0
        stdout: SplitParser {
            onRead: evenement => racine.ouvertures = Math.max(0, racine.ouvertures + (evenement.startsWith("OPEN") ? 1 : -1))
        }
    }
}
