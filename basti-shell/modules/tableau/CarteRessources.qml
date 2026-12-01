import QtQuick
import Quickshell.Io
import qs.services

// Lecture directe de /proc/stat, /proc/meminfo et thermal_zone via FileView : zéro fork/exec périodique.
Carte {
    id: racine

    property bool actif: false

    property real cpu: 0
    property real memoire: 0
    property real temperature: 0
    property var precedent: null
    property bool prete: false
    property real remplissage: 1
    property string cheminTemp: ""
    property bool deplie: Parametres.valeur("tableau.detailsOuverts")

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

    function lireTout() {
        fStat.reload();
        fMem.reload();
        if (cheminTemp !== "")
            fTemp.reload();
    }

    Component.onCompleted: trouverTemp.running = true

    onActifChanged: {
        if (actif) {
            deplie = Parametres.valeur("tableau.detailsOuverts");
            lireTout();
        } else {
            precedent = null;
            prete = false;
        }
    }

    Process {
        id: trouverTemp
        command: ["sh", "-c", "for t in x86_pkg_temp Tctl k10temp coretemp acpitz; do for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat \"$z/type\" 2>/dev/null)\" = \"$t\" ] && [ -r \"$z/temp\" ] && { echo \"$z/temp\"; exit 0; }; done; done; for z in /sys/class/thermal/thermal_zone*; do [ -r \"$z/temp\" ] && { echo \"$z/temp\"; exit 0; }; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p !== "") {
                    racine.cheminTemp = p;
                    if (racine.actif)
                        fTemp.reload();
                }
            }
        }
    }

    FileView {
        id: fStat
        path: racine.actif ? "/proc/stat" : ""
        onLoaded: {
            const premiere = text().split("\n")[0];
            if (!premiere)
                return;
            const t = premiere.trim().split(/\s+/).slice(1).map(Number);
            const total = t.reduce((a, b) => a + b, 0);
            const repos = (t[3] || 0) + (t[4] || 0);
            if (racine.precedent && total > racine.precedent.total) {
                racine.cpu = Math.max(0, Math.min(1, 1 - (repos - racine.precedent.repos) / (total - racine.precedent.total)));
                racine.prete = true;
            }
            const premier = racine.precedent === null;
            racine.precedent = { "total": total, "repos": repos };
            if (premier && racine.actif)
                deuxieme.restart();
        }
    }

    FileView {
        id: fMem
        path: racine.actif ? "/proc/meminfo" : ""
        onLoaded: {
            let total = 0, dispo = 0;
            const lignes = text().split("\n");
            for (let i = 0; i < lignes.length; i++) {
                if (lignes[i].startsWith("MemTotal:"))
                    total = parseInt(lignes[i].split(/\s+/)[1]) || 0;
                else if (lignes[i].startsWith("MemAvailable:"))
                    dispo = parseInt(lignes[i].split(/\s+/)[1]) || 0;
                if (total > 0 && dispo > 0)
                    break;
            }
            if (total > 0)
                racine.memoire = Math.max(0, Math.min(1, 1 - dispo / total));
        }
    }

    FileView {
        id: fTemp
        path: racine.cheminTemp
        onLoaded: {
            const v = parseInt(text().trim()) || 0;
            if (v > 0)
                racine.temperature = v / 1000;
        }
    }

    Timer {
        id: deuxieme
        interval: 500
        onTriggered: if (racine.actif) fStat.reload()
    }

    Timer {
        interval: 2000
        repeat: true
        running: racine.actif
        onTriggered: racine.lireTout()
    }

    Column {
        width: parent.width
        spacing: Theme.espaceMoyen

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

        Item {
            width: parent.width
            height: 24

            Text {
                anchors.centerIn: parent
                text: (racine.deplie ? "expand_less" : "expand_more")
                color: zoneDetails.containsMouse ? Theme.primary : Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(22)
            }

            MouseArea {
                id: zoneDetails
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: racine.deplie = !racine.deplie
            }
        }

        DetailsSysteme {
            width: parent.width
            visible: racine.deplie
            actif: racine.actif && racine.deplie
        }
    }
}
