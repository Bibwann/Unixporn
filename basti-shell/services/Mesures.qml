pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Charge, mémoire, température, disque et applis gourmandes, pour le tableau et les bulles.
// Rien n'est lu tant qu'aucun affichage ne s'est inscrit.
Singleton {
    id: racine

    property int clients: 0
    readonly property bool actif: clients > 0
    property int curieux: 0             // détails dépliés : eux aussi montrent les applis gourmandes
    readonly property bool avecApplis: actif && (curieux > 0 || Flottants.bulles.indexOf("gourmande") >= 0)
    onAvecApplisChanged: if (avecApplis) applis.running = true

    property bool prete: false          // la charge demande deux relevés
    property real cpu: 0
    property var coeurs: []             // charge de 0 à 1 par cœur logique
    property real temperature: 0
    property var memoire: ({ "pris": 0, "total": 0, "echange": 0 })   // en Kio
    property var stockage: ({ "pris": 0, "total": 0 })
    property var gourmandes: []         // [{ nom, kio }]
    property real allumage: 0           // secondes

    property var precedent: []
    property string cheminTemp: ""
    // noms de processus (tronqués à 15 caractères par le noyau) sous leur nom courant
    readonly property var noms: ({ "xdg-desktop-por": "Portail KDE", "kwin_wayland": "KWin", "qs": "basti-shell" })

    function gio(kio) {
        return (kio / 1048576).toFixed(1).replace(".", ",");
    }

    function lire() {
        stat.reload();
        meminfo.reload();
        uptime.reload();
        if (cheminTemp !== "")
            capteur.reload();
    }

    onActifChanged: {
        precedent = [];
        prete = false;
        if (actif) {
            lire();
            deuxieme.restart();
            disque.running = true;
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "for t in x86_pkg_temp Tctl k10temp coretemp acpitz; do for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat \"$z/type\" 2>/dev/null)\" = \"$t\" ] && [ -r \"$z/temp\" ] && { echo \"$z/temp\"; exit 0; }; done; done; for z in /sys/class/thermal/thermal_zone*; do [ -r \"$z/temp\" ] && { echo \"$z/temp\"; exit 0; }; done"]
        stdout: StdioCollector {
            onStreamFinished: racine.cheminTemp = text.trim()
        }
    }

    FileView {
        id: stat
        path: racine.actif ? "/proc/stat" : ""
        onLoaded: {
            const mesures = text().split("\n").filter(l => l.startsWith("cpu")).map(l => {
                const t = l.trim().split(/\s+/).slice(1).map(Number);
                return { "total": t.reduce((a, b) => a + b, 0), "repos": (t[3] || 0) + (t[4] || 0) };
            });
            if (racine.precedent.length === mesures.length) {
                const charges = mesures.map((m, i) => {
                    const total = m.total - racine.precedent[i].total;
                    return total > 0 ? Math.max(0, Math.min(1, 1 - (m.repos - racine.precedent[i].repos) / total)) : 0;
                });
                racine.cpu = charges[0];
                racine.coeurs = charges.slice(1);
                racine.prete = true;
            }
            racine.precedent = mesures;
        }
    }

    FileView {
        id: meminfo
        path: racine.actif ? "/proc/meminfo" : ""
        onLoaded: {
            const v = {};
            for (const l of text().split("\n")) {
                const [cle, reste] = l.split(":");
                v[cle] = parseInt(reste);
            }
            racine.memoire = { "pris": v.MemTotal - v.MemAvailable, "total": v.MemTotal, "echange": v.SwapTotal - v.SwapFree };
        }
    }

    FileView {
        id: uptime
        path: racine.actif ? "/proc/uptime" : ""
        onLoaded: racine.allumage = parseFloat(text())
    }

    FileView {
        id: capteur
        path: racine.cheminTemp
        onLoaded: {
            const v = parseInt(text().trim()) || 0;
            if (v > 0)
                racine.temperature = v / 1000;
        }
    }

    Process {
        id: disque
        command: ["df", "--output=used,size", "-k", "/home"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [pris, total] = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                if (total > 0)
                    racine.stockage = { "pris": pris, "total": total };
            }
        }
    }

    // mémoire privée (résidente moins partagée) additionnée par nom de programme : les trois plus grosses
    Process {
        id: applis
        command: ["bash", "-c", "for d in /proc/[0-9]*; do read -r _ r s _ 2>/dev/null < $d/statm && read -r n 2>/dev/null < $d/comm && printf '%s %s\\n' $(((r - s) * 4)) \"$n\"; done"
            + " | awk '{k = $1; sub(/^[0-9-]+ /, \"\"); somme[$0] += k} END {for (n in somme) print somme[n], n}' | sort -rn | head -3"]
        stdout: StdioCollector {
            onStreamFinished: racine.gourmandes = text.trim().split("\n").filter(l => l !== "").map(l => {
                const coupe = l.indexOf(" ");
                const nom = l.slice(coupe + 1);
                return { "nom": racine.noms[nom] ?? nom.charAt(0).toUpperCase() + nom.slice(1), "kio": Number(l.slice(0, coupe)) };
            })
        }
    }

    Timer {
        id: deuxieme
        interval: 500
        onTriggered: if (racine.actif) stat.reload()
    }

    Timer {
        interval: 2000
        repeat: true
        running: racine.actif
        onTriggered: racine.lire()
    }

    Timer {
        interval: 30000
        repeat: true
        running: racine.avecApplis
        onTriggered: applis.running = true
    }
}
