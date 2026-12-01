import QtQuick
import Quickshell.Io
import qs.services

// Détails sous les jauges : charge par cœur, mémoire, disque, durée d'allumage. Lu seulement tant que `actif`.
Column {
    id: racine

    property bool actif: false
    property var coeurs: []             // charge de 0 à 1 par cœur logique
    property var precedent: []
    property var lignes: ({})

    spacing: 8

    function noter(cle, valeur) {
        lignes = Object.assign({}, lignes, { [cle]: valeur });
    }

    function gio(kio) {
        return (kio / 1048576).toFixed(1).replace(".", ",");
    }

    function duree(s) {
        const j = Math.floor(s / 86400);
        const h = Math.floor(s % 86400 / 3600);
        const m = Math.floor(s % 3600 / 60);
        return (j > 0 ? j + " j " : "") + h + " h " + String(m).padStart(2, "0");
    }

    onActifChanged: {
        precedent = [];
        if (actif)
            disque.running = true;
    }

    FileView {
        id: stat
        path: racine.actif ? "/proc/stat" : ""
        onLoaded: {
            const mesures = text().split("\n").filter(l => /^cpu\d/.test(l)).map(l => {
                const t = l.split(/\s+/).slice(1).map(Number);
                return { "total": t.reduce((a, b) => a + b, 0), "repos": t[3] + t[4] };
            });
            if (racine.precedent.length === mesures.length)
                racine.coeurs = mesures.map((m, i) => {
                    const total = m.total - racine.precedent[i].total;
                    return total > 0 ? Math.max(0, 1 - (m.repos - racine.precedent[i].repos) / total) : 0;
                });
            racine.precedent = mesures;
        }
    }

    FileView {
        id: memoire
        path: racine.actif ? "/proc/meminfo" : ""
        onLoaded: {
            const v = {};
            for (const l of text().split("\n")) {
                const [cle, reste] = l.split(":");
                v[cle] = parseInt(reste);
            }
            racine.noter("memoire", racine.gio(v.MemTotal - v.MemAvailable) + " / " + racine.gio(v.MemTotal) + " Gio");
            racine.noter("echange", racine.gio(v.SwapTotal - v.SwapFree) + " / " + racine.gio(v.SwapTotal) + " Gio");
        }
    }

    FileView {
        id: allumage
        path: racine.actif ? "/proc/uptime" : ""
        onLoaded: racine.noter("allumage", racine.duree(parseFloat(text())))
    }

    FileView {
        id: charge
        path: racine.actif ? "/proc/loadavg" : ""
        onLoaded: racine.noter("charge", text().split(" ").slice(0, 3).join("  ").replace(/\./g, ","))
    }

    Process {
        id: disque
        command: ["df", "--output=used,size", "-k", "/home"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [pris, total] = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                if (total > 0)
                    racine.noter("disque", racine.gio(pris) + " / " + racine.gio(total) + " Gio");
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: racine.actif
        onTriggered: {
            stat.reload();
            memoire.reload();
            allumage.reload();
            charge.reload();
        }
    }

    // une barre par cœur
    Row {
        width: parent.width
        height: 36
        spacing: 3

        Repeater {
            model: racine.coeurs.length

            Rectangle {
                required property int index

                width: (parent.width - (racine.coeurs.length - 1) * 3) / racine.coeurs.length
                height: parent.height
                radius: 2
                color: Theme.surfaceContainerHighest

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(2, parent.height * (racine.coeurs[parent.index] ?? 0))
                    radius: 2
                    color: Theme.primary
                }
            }
        }
    }

    Repeater {
        model: [
            { "cle": "memoire", "nom": "Mémoire" },
            { "cle": "echange", "nom": "Swap" },
            { "cle": "disque", "nom": "Disque (/home)" },
            { "cle": "charge", "nom": "Charge (1, 5, 15 min)" },
            { "cle": "allumage", "nom": "Allumé depuis" }
        ]

        Item {
            id: ligne

            required property var modelData

            width: racine.width
            height: nom.implicitHeight

            Text {
                id: nom
                text: ligne.modelData.nom
                color: Theme.texteSecondaire
                font.family: Theme.policeTexte
                font.pixelSize: Theme.px(12)
                renderType: Text.NativeRendering
            }
            Text {
                anchors.right: parent.right
                text: racine.lignes[ligne.modelData.cle] ?? "…"
                color: Theme.texte
                font.family: Theme.policeTexte
                font.pixelSize: Theme.px(12)
                renderType: Text.NativeRendering
            }
        }
    }
}
