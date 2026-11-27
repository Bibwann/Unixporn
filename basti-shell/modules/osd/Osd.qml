import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs.services

// Bulle OSD compacte en bas-centre : volume, muet, micro, luminosité (touches Fn).
// N'alloue aucun polling : PipeWire notifie par signal et la luminosité passe par FileView(watchChanges).
Scope {
    id: racine

    property bool actif: false
    property string icone: "volume_up"
    property real valeur: 0
    property bool grise: false
    property string texte: ""

    property bool pretSon: false
    property bool pretMicro: false
    property bool pretLum: false
    property string dossierLum: ""
    property real maxLum: 100

    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property var micro: Pipewire.defaultAudioSource

    function afficher(ic, val, estGrise, label) {
        if (!Parametres.valeur("osd.actif") || Etat.panneau === "reglages")
            return;
        icone = ic;
        valeur = Math.max(0, Math.min(1, val));
        grise = estGrise;
        texte = label;
        actif = true;
        masquer.interval = Math.max(600, Math.round((Parametres.valeur("osd.duree") ?? 1.6) * 1000));
        masquer.restart();
    }

    Timer {
        id: masquer
        interval: 1600
        onTriggered: racine.actif = false
    }

    // ignore les signaux initiaux au démarrage du shell
    Timer {
        id: amorce
        interval: 1500
        running: true
        onTriggered: {
            racine.pretSon = true;
            racine.pretMicro = true;
            racine.pretLum = true;
        }
    }

    PwObjectTracker {
        objects: {
            const l = [];
            if (racine.sortie) l.push(racine.sortie);
            if (racine.micro) l.push(racine.micro);
            return l;
        }
    }

    Connections {
        target: racine.sortie?.audio ?? null
        function onVolumesChanged() {
            if (!racine.pretSon) return;
            const v = racine.sortie.audio.volume;
            const m = racine.sortie.audio.muted;
            racine.afficher(m ? "volume_off" : (v < 0.4 ? "volume_down" : "volume_up"), v, m, Math.round(v * 100) + " %");
        }
        function onMutedChanged() {
            if (!racine.pretSon) return;
            const v = racine.sortie.audio.volume;
            const m = racine.sortie.audio.muted;
            racine.afficher(m ? "volume_off" : (v < 0.4 ? "volume_down" : "volume_up"), v, m, m ? "Muet" : Math.round(v * 100) + " %");
        }
    }

    Connections {
        target: racine.micro?.audio ?? null
        function onMutedChanged() {
            if (!racine.pretMicro) return;
            const m = racine.micro.audio.muted;
            racine.afficher(m ? "mic_off" : "mic", m ? 0 : racine.micro.audio.volume, m, m ? "Micro coupé" : "Micro actif");
        }
    }

    Process {
        id: trouverBacklight
        running: true
        command: ["sh", "-c", "ls -1 /sys/class/backlight 2>/dev/null | head -n 1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = text.trim();
                if (d !== "")
                    racine.dossierLum = "/sys/class/backlight/" + d;
            }
        }
    }

    FileView {
        path: racine.dossierLum !== "" ? (racine.dossierLum + "/max_brightness") : ""
        onLoaded: {
            const m = parseFloat(text().trim());
            if (m > 0)
                racine.maxLum = m;
        }
    }

    FileView {
        path: racine.dossierLum !== "" ? (racine.dossierLum + "/brightness") : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (!racine.pretLum || racine.maxLum <= 0)
                return;
            const b = parseFloat(text().trim());
            if (!isNaN(b)) {
                const pct = Math.max(0, Math.min(1, b / racine.maxLum));
                racine.afficher("brightness_6", pct, false, Math.round(pct * 100) + " %");
            }
        }
    }

    PanelWindow {
        id: fenetre

        property real prog: racine.actif ? 1 : 0
        Behavior on prog {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }

        visible: prog > 0.01
        anchors.bottom: true
        margins.bottom: 56
        implicitWidth: 244
        implicitHeight: 54
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "basti-osd"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.alpha(Theme.surface, 0.94)
            border.width: 1
            border.color: Theme.outlineVariant
            opacity: fenetre.prog
            transform: Translate { y: (1 - fenetre.prog) * 12 }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 12

                Text {
                    text: racine.icone
                    color: racine.grise ? Theme.texteSecondaire : Theme.primary
                    font.family: Theme.policeIcones
                    font.pixelSize: 22
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 8
                    radius: 4
                    color: Theme.surfaceContainerHigh
                    clip: true

                    Rectangle {
                        height: parent.height
                        width: parent.width * racine.valeur
                        radius: 4
                        color: racine.grise ? Theme.outlineVariant : Theme.primary

                        Behavior on width {
                            NumberAnimation { duration: 110; easing.type: Theme.courbeDouce }
                        }
                    }
                }

                Text {
                    Layout.minimumWidth: 40
                    horizontalAlignment: Text.AlignRight
                    text: racine.texte
                    color: Theme.texte
                    font.family: Theme.policeTexte
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
