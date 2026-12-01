pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services

// Fond choisi selon l'alimentation et le profil. La vidéo tourne dans l'unité `basti-fond` (confinée, hors du
// shell), jamais en profil Économie ; gelée quand on quitte le bureau, arrêtée après dix minutes d'absence.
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

    // La vidéo joue tant que le bureau se voit : « montrer le bureau », ou des fenêtres opaques qui laissent
    // plus d'un septième de l'écran découvert. Jamais derrière l'écran de verrouillage.
    readonly property bool surBureau: !Kwin.verrouille && (Kwin.bureauAffiche || Kwin.apercu || !Kwin.bureauCouvert)
    property bool dormante: false       // absence prolongée : rendu arrêté pour rendre sa mémoire

    // L'écran de verrouillage suit : la vidéo quand elle est permise (en copie ré-encodée), sinon l'image.
    readonly property string choixVerrou: Parametres.charge && Parametres.valeur("fond.parLeShell") ? video + "\n" + imageBase : ""
    onChoixVerrouChanged: if (choixVerrou !== "") delaiVerrou.restart()

    Timer {
        id: delaiVerrou
        interval: 1500
        onTriggered: {
            if (verrou.running) {
                restart();
                return;
            }
            verrou.command = [Quickshell.shellDir + "/bridge/fond-verrou.sh", racine.video, racine.imageBase];
            verrou.running = true;
        }
    }

    Process {
        id: verrou
        stderr: SplitParser {
            onRead: ligne => console.warn(ligne)
        }
    }

    readonly property string binaire: Quickshell.shellDir + "/bridge/fond-rs/target/release/basti-fond"

    // une seule commande à la fois : « freeze » ne peut pas arriver après un « thaw » demandé plus tard
    function geler() {
        if (!enLecture || gel.running)
            return;
        gel.gele = !surBureau;
        gel.command = ["systemctl", "--user", gel.gele ? "freeze" : "thaw", "basti-fond"];
        gel.running = true;
    }

    // arrête l'unité précédente puis lance la vidéo voulue
    function relancer() {
        enLecture = false;
        if (lecture.running) {
            coupe = true;
            lecture.running = false;
        }
        arret.running = true;
    }

    property bool coupe: false      // le suivi en cours est arrêté par nous

    // l'ancien suivi et l'arrêt de l'unité finissent dans un ordre quelconque : le second des deux démarre
    function demarrer() {
        if (video !== "" && !dormante && !arret.running && !lecture.running)
            lecture.running = true;
    }

    onVideoChanged: {
        echecs = 0;
        reprise.stop();
        relancer();
    }
    onSurBureauChanged: {
        // la vue d'ensemble ne relance pas un rendu arrêté : la bascule en cours donnait un écran noir ; elle montre l'image
        if (surBureau && dormante && !Kwin.apercu) {
            dormante = false;
            relancer();
        } else {
            geler();
        }
    }
    onEnLectureChanged: if (!surBureau) geler()

    Process {
        id: gel
        property bool gele: false
        onExited: if (gele === racine.surBureau) racine.geler()
    }

    property int echecs: 0

    // un rendu tombé repart, trois fois au plus ; le compteur repart avec la vidéo suivante
    Timer {
        id: reprise
        interval: 5000
        onTriggered: racine.relancer()
    }

    // gelée, la vidéo ne coûte que sa mémoire et reprend aussitôt : on ne l'arrête qu'après une longue absence
    Timer {
        interval: 600000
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
        onExited: racine.demarrer()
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
        onExited: code => {
            racine.enLecture = false;
            if (racine.coupe) {
                racine.coupe = false;
                racine.demarrer();
            } else if (code !== 0 && racine.video !== "" && !racine.dormante && racine.echecs < 3) {
                racine.echecs++;
                reprise.restart();
            }
        }
    }
}
