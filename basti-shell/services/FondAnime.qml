pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services

// Fond choisi selon l'alimentation et le profil. La vidéo tourne dans l'unité `basti-fond` (confinée, hors du
// shell), jamais en profil Économie ; gelée quand on quitte le bureau, arrêtée après une minute d'absence.
Singleton {
    id: racine

    readonly property string imageBase: Parametres.valeur("fond.actuel") || (Quickshell.env("HOME") + "/Pictures/Wallpapers/outer-wilds.jpg")
    readonly property string choixSecteur: Parametres.valeur("fond.secteur")
    readonly property bool surSecteur: !UPower.onBattery
    readonly property string image: surSecteur && choixSecteur !== "" && !choixSecteur.startsWith("video:") ? choixSecteur : imageBase
    readonly property bool animationPermise: PowerProfiles.profile !== PowerProfile.PowerSaver
        && (surSecteur || Parametres.valeur("fond.videoSurBatterie"))
    readonly property string video: animationPermise && choixSecteur.startsWith("video:") && Parametres.valeur("fond.parLeShell") ? choixSecteur.slice(6) : ""
    property bool enLecture: false      // première image affichée par le rendu

    // La vidéo ne joue que quand on regarde le bureau : « montrer le bureau », aucune fenêtre au premier
    // plan, ou une fenêtre au premier plan translucide qui ne laisse rien d'opaque couvrir l'écran.
    readonly property bool surBureau: Kwin.bureauAffiche
        || !Kwin.fenetresDuBureau.some(f => !f.reduite && !f.translucide && (f.active || f.pleinEcran || f.couvre))
    property bool dormante: false       // absence prolongée : rendu arrêté pour rendre sa mémoire

    readonly property string binaire: Quickshell.shellDir + "/bridge/fond-rs/target/release/basti-fond"

    function geler() {
        if (enLecture)
            Quickshell.execDetached(["systemctl", "--user", surBureau ? "thaw" : "freeze", "basti-fond"]);
    }

    // arrête l'unité précédente puis lance la vidéo voulue
    function relancer() {
        enLecture = false;
        lecture.running = false;
        arret.running = true;
    }

    onVideoChanged: relancer()
    onSurBureauChanged: {
        if (surBureau && dormante) {
            dormante = false;
            relancer();
        } else {
            geler();
        }
    }
    onEnLectureChanged: if (!surBureau) geler()

    Timer {
        interval: 60000
        running: !racine.surBureau && racine.video !== "" && !racine.dormante
        onTriggered: {
            racine.dormante = true;
            racine.relancer();
        }
    }
    Component.onCompleted: relancer()

    Process {
        id: arret
        // une unité gelée ne s'arrête pas : la dégeler d'abord
        command: ["sh", "-c", "systemctl --user thaw basti-fond 2>/dev/null; systemctl --user stop basti-fond 2>/dev/null; true"]
        onExited: if (racine.video !== "" && !racine.dormante) lecture.running = true
    }

    Process {
        id: lecture
        command: ["systemd-run", "--user", "--unit=basti-fond", "--collect", "--quiet", "--wait", "--pipe",
            "-p", "BindsTo=basti-shell.service", "-p", "MemoryMax=600M", racine.binaire, "jouer", racine.video]
        stdout: SplitParser {
            onRead: ligne => {
                if (ligne === "lecture")
                    racine.enLecture = true;
            }
        }
        stderr: SplitParser {
            onRead: ligne => {
                if (ligne.startsWith("basti-fond"))
                    console.warn(ligne);
            }
        }
        // rendu arrêté : l'image fixe reprend sa place
        onExited: racine.enLecture = false
    }
}
