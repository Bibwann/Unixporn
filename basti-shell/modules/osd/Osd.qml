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
    property bool garder: false
    property string icone: "volume_up"
    property real valeur: 0
    property bool afficherBarre: true
    property bool grise: false
    property string texte: ""

    property bool pretSon: false
    property bool pretMicro: false

    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property var micro: Pipewire.defaultAudioSource

    function afficher(ic, val, estGrise, label) {
        if (!Parametres.valeur("osd.actif") || Etat.panneau === "reglages")
            return;
        icone = ic;
        afficherBarre = val >= 0;
        valeur = val >= 0 ? Math.max(0, Math.min(1, val)) : 0;
        grise = estGrise;
        texte = label;
        decharger.stop();
        garder = true;
        actif = true;
        masquer.interval = Math.max(600, Math.round((Parametres.valeur("osd.duree") ?? 1.6) * 1000));
        masquer.restart();
    }

    Timer {
        id: masquer
        interval: 1600
        onTriggered: {
            racine.actif = false;
            decharger.restart();
        }
    }

    Timer {
        id: decharger
        interval: 260
        onTriggered: if (!racine.actif) racine.garder = false
    }

    // ignore les signaux initiaux au démarrage du shell
    Timer {
        id: amorce
        interval: 1500
        running: true
        onTriggered: {
            racine.pretSon = true;
            racine.pretMicro = true;
        }
    }

    // Reçoit les événements matériels natifs KDE (org.kde.osdService via basti-pont : luminosité écran/clavier, pavé tactile, disposition clavier)
    Connections {
        target: Kwin
        function onOsd(ic, val, txt) {
            racine.afficher(ic, val, val === 0 && (ic === "do_not_touch" || ic === "volume_off" || ic === "mic_off"), txt);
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
            if (!racine.pretSon || !racine.sortie?.ready || !racine.sortie?.audio) return;
            const v = racine.sortie.audio.volume;
            if (!Number.isFinite(v)) return;
            const m = racine.sortie.audio.muted;
            racine.afficher(m ? "volume_off" : (v < 0.4 ? "volume_down" : "volume_up"), v, m, Math.round(v * 100) + " %");
        }
        function onMutedChanged() {
            if (!racine.pretSon || !racine.sortie?.ready || !racine.sortie?.audio) return;
            const v = racine.sortie.audio.volume;
            if (!Number.isFinite(v)) return;
            const m = racine.sortie.audio.muted;
            racine.afficher(m ? "volume_off" : (v < 0.4 ? "volume_down" : "volume_up"), v, m, m ? "Muet" : Math.round(v * 100) + " %");
        }
    }

    Connections {
        target: racine.micro?.audio ?? null
        function onMutedChanged() {
            if (!racine.pretMicro || !racine.micro?.ready || !racine.micro?.audio) return;
            const m = racine.micro.audio.muted;
            const v = racine.micro.audio.volume;
            racine.afficher(m ? "mic_off" : "mic", m || !Number.isFinite(v) ? 0 : v, m, m ? "Micro coupé" : "Micro actif");
        }
    }

    LazyLoader {
        active: racine.actif || racine.garder

        PanelWindow {
            id: fenetre

            property real prog: 0
            Component.onCompleted: Qt.callLater(() => { prog = Qt.binding(() => racine.actif ? 1 : 0); })
            Behavior on prog {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }

            visible: true
            anchors.bottom: true
            margins.bottom: 56 + (Theme.barreEnBas ? Theme.hauteurBarre + (Parametres.valeur("barre.forme") === "flottante" ? Theme.espaceMoyen : 0) : 0)
            implicitWidth: 244
            implicitHeight: 54
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "on-screen-display"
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
                        textFormat: Text.PlainText
                        text: racine.icone
                        color: racine.grise ? Theme.texteSecondaire : Theme.primary
                        font.family: Theme.policeIcones
                        font.pixelSize: Theme.px(22)
                    }

                    Rectangle {
                        visible: racine.afficherBarre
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
                        Layout.fillWidth: !racine.afficherBarre
                        Layout.minimumWidth: 40
                        horizontalAlignment: racine.afficherBarre ? Text.AlignRight : Text.AlignLeft
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: racine.texte
                        color: Theme.texte
                        font.family: Theme.policeTexte
                        font.pixelSize: Theme.px(12)
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }
            }
        }
    }
}
