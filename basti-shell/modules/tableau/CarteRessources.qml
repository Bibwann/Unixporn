import QtQuick
import Quickshell.Io
import qs.services

Carte {
    id: racine

    property bool actif: false

    property real cpu: 0
    property real memoire: 0
    property real temperature: 0
    property var precedent: null
    // vrai dès que deux échantillons ont permis de calculer le CPU
    property bool prete: false
    property real remplissage: 1

    function remplirJauges(delai) {
        remplir.stop();
        if (Theme.niveauAnim === 0) {
            remplissage = 1;
            return;
        }
        remplissage = 0;
        attente.duration = delai;
        remplir.start();
    }

    SequentialAnimation {
        id: remplir
        PauseAnimation { id: attente }
        NumberAnimation {
            target: racine
            property: "remplissage"
            to: 1
            duration: Theme.dureeLente * 1.6
            easing.type: Easing.OutCubic
        }
    }

    function analyser(sortie) {
        const lignes = sortie.trim().split("\n");
        const t = lignes[0].trim().split(/\s+/).slice(1).map(Number);
        const total = t.reduce((a, b) => a + b, 0);
        const repos = t[3] + t[4];
        if (precedent && total > precedent.total) {
            cpu = 1 - (repos - precedent.repos) / (total - precedent.total);
            prete = true;
        }
        const premier = precedent === null;
        precedent = { "total": total, "repos": repos };
        if (premier)
            deuxieme.restart();

        const memTotal = parseInt(lignes[1].split(/\s+/)[1]);
        const memDispo = parseInt(lignes[2].split(/\s+/)[1]);
        memoire = 1 - memDispo / memTotal;

        temperature = (parseInt(lignes[3]) || 0) / 1000;
    }

    onActifChanged: {
        if (actif)
            lecture.running = true;
        else {
            precedent = null;
            prete = false;
        }
    }

    // second échantillon rapproché : le CPU s'affiche sans attendre 2 s
    Timer {
        id: deuxieme
        interval: 500
        onTriggered: lecture.running = true
    }

    Process {
        id: lecture
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; "
            + "for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat $z/type)\" = x86_pkg_temp ] && cat $z/temp; done"]
        stdout: StdioCollector {
            onStreamFinished: racine.analyser(text)
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: racine.actif
        onTriggered: lecture.running = true
    }

    Row {
        width: parent.width

        Jauge {
            width: parent.width / 3
            entree: racine.remplissage
            valeur: racine.prete ? racine.cpu : 0
            texte: racine.prete ? Math.round(racine.cpu * 100) + "%" : "…"
            icone: "memory"
            etiquette: "CPU"
            couleur: Theme.primary
        }

        Jauge {
            width: parent.width / 3
            entree: racine.remplissage
            valeur: racine.memoire
            texte: Math.round(racine.memoire * 100) + "%"
            icone: "memory_alt"
            etiquette: "RAM"
            couleur: Theme.secondary
        }

        Jauge {
            width: parent.width / 3
            entree: racine.remplissage
            valeur: Math.min(1, racine.temperature / 100)
            texte: Math.round(racine.temperature) + "°C"
            icone: "thermostat"
            etiquette: "Temp."
            couleur: Theme.tertiary
        }
    }
}
