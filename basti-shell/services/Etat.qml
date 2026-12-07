pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking

Singleton {
    id: racine

    property string panneau: ""
    property bool personnaliser: false
    property bool cafeine: false
    property int cafeineMinutes: 0   // 0 = illimité, sinon durée choisie
    property date cafeineFin
    // l'heure de fin plutôt qu'un décompte : rien à redessiner chaque seconde
    readonly property string cafeineTexte: !cafeine ? "Empêche la veille"
        : cafeineMinutes > 0 ? "Jusqu'à " + Qt.formatTime(cafeineFin, "HH:mm") : "Sans limite"

    // L'inhibition vit dans sa propre unité : un rechargement du shell ne la coupe pas. KDE la voit par
    // PowerDevil (veille, écran) et par l'écran de veille (verrouillage automatique) ; le capot fermé endort quand même.
    function activerCafeine(minutes) {
        if (minutes > 0)
            cafeineFin = new Date(Date.now() + minutes * 60000);
        cafeineMinutes = minutes || 0;
        cafeine = true;
        appliquerCafeine();
    }

    function couperCafeine() {
        cafeine = false;
        cafeineMinutes = 0;
        appliquerCafeine();
    }

    function basculerCafeine() {
        if (cafeine)
            couperCafeine();
        else
            activerCafeine(0);
    }

    property bool _cafeineRelance: false

    function appliquerCafeine() {
        if (procCafeine.running) {
            _cafeineRelance = true;
            return;
        }
        const arret = "systemctl --user stop basti-cafeine.service 2>/dev/null";
        if (!cafeine) {
            procCafeine.command = ["sh", "-c", arret + "; true"];
        } else {
            const fin = cafeineMinutes > 0 ? cafeineFin.getTime() : 0;
            procCafeine.command = ["sh", "-c", arret + "; exec systemd-run --user --quiet --collect --unit=basti-cafeine"
                + " --description=\"$1\" -p BindsTo=basti-shell.service kde-inhibit --power --screenSaver sleep \"$2\"",
                "sh", "basti-cafeine " + cafeineMinutes + " " + fin,
                cafeineMinutes > 0 ? String(cafeineMinutes * 60) : "infinity"];
        }
        procCafeine.running = true;
    }

    // comparée à l'heure : un décompte ne court pas pendant la veille et laisserait la caféine déborder
    Timer {
        interval: 20000
        repeat: true
        triggeredOnStart: true
        running: racine.cafeine && racine.cafeineMinutes > 0
        onTriggered: if (Date.now() >= racine.cafeineFin.getTime()) racine.couperCafeine()
    }

    Process {
        id: procCafeine
        onExited: code => {
            if (racine._cafeineRelance) {
                racine._cafeineRelance = false;
                racine.appliquerCafeine();
            } else if (code !== 0) {
                console.warn("caféine : l'inhibition n'a pas démarré, code", code);
                racine.cafeine = false;
            }
        }
    }

    // au chargement : reprendre une caféine déjà en cours
    Process {
        running: true
        command: ["systemctl", "--user", "show", "basti-cafeine.service", "-p", "ActiveState", "-p", "Description"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/^Description=basti-cafeine (\d+) (\d+)$/m);
                if (!m || !/^ActiveState=active$/m.test(text))
                    return;
                // la fin d'abord : le contrôle part dès que la caféine et sa durée sont posées
                racine.cafeineFin = new Date(Number(m[2]));
                racine.cafeineMinutes = Number(m[1]);
                racine.cafeine = true;
            }
        }
    }

    // ——— mode avion : Wi-Fi et Bluetooth coupés ensemble, remis comme ils étaient ———
    readonly property bool modeAvion: !Networking.wifiEnabled && !(Bluetooth.defaultAdapter?.enabled ?? false)
    property var avantAvion: ({ "wifi": true, "bluetooth": true })

    function basculerAvion() {
        const adaptateur = Bluetooth.defaultAdapter;
        const sortie = modeAvion;
        if (!sortie)
            avantAvion = { "wifi": Networking.wifiEnabled, "bluetooth": adaptateur?.enabled ?? false };
        Networking.wifiEnabled = sortie && avantAvion.wifi;
        if (adaptateur)
            adaptateur.enabled = sortie && avantAvion.bluetooth;
    }

    // la vue d'ensemble de KWin, pas une copie
    readonly property var commandeApercu: ["dbus-send", "--session", "--dest=org.kde.kglobalaccel", "--type=method_call",
        "/component/kwin", "org.kde.kglobalaccel.Component.invokeShortcut", "string:Overview"]

    function ouvrirApercu() {
        fermer();
        Quickshell.execDetached(commandeApercu);
    }

    function ouvrirPersonnaliser() {
        panneau = "";
        personnaliser = true;
    }

    property string ongletDemande: ""     // nom d'onglet de Personnaliser à montrer (IPC)

    function ouvrirOnglet(nom) {
        ongletDemande = nom;
        personnaliser = true;
    }

    function basculer(nom) {
        if (nom === "copilot") {
            const choix = Parametres.valeur("raccourcis.copilot");
            if (choix === "apercu")
                ouvrirApercu();
            else if (choix !== "aucun" && choix !== "copilot")   // « copilot » se rappellerait sans fin
                basculer(choix);
            return;
        }
        if (nom === "personnaliser") {
            personnaliser = !personnaliser;
            panneau = "";
            return;
        }
        panneau = panneau === nom ? "" : nom;
    }

    function fermer() {
        panneau = "";
    }

    // Lance une appli utilisateur hors du cgroup de basti-shell et sans ses variables d'env internes.
    function lancerAppli(commande, dossier) {
        if (!commande || commande.length === 0)
            return;
        const args = ["systemd-run", "--user", "--scope", "--collect", "--quiet", "--slice=app.slice", "--expand-environment=no"];
        if (dossier && String(dossier).startsWith("/"))
            args.push("--working-directory=" + dossier);
        args.push("--", "env", "-u", "QSG_RENDER_LOOP", "-u", "MALLOC_ARENA_MAX", "--");
        for (let i = 0; i < commande.length; i++)
            args.push(String(commande[i]));
        Quickshell.execDetached(args);
    }

    property string iconeLancee: ""     // appli en cours de lancement, le temps de son animation
    signal lancement

    function lancerEntree(entree) {
        if (!entree)
            return;
        if (Parametres.valeur("animations.lancement") && Theme.niveauAnim > 0 && entree.icon) {
            iconeLancee = entree.icon;
            lancement();
        }
        const cmd = entree.command;
        if (!cmd || cmd.length === 0) {
            entree.execute();
            return;
        }
        const liste = [];
        if (entree.runInTerminal)
            liste.push("basti-term", "--");
        for (let i = 0; i < cmd.length; i++) {
            const raw = String(cmd[i]);
            if (raw === "%i" || raw === "%k")
                continue;
            if ((raw === "--icon" || raw === "-icon") && i + 1 < cmd.length && String(cmd[i + 1]) === "%i") {
                i++;
                continue;
            }
            if (raw === "%c") {
                if (entree.name)
                    liste.push(entree.name);
                continue;
            }
            if (/^%[fFuUdDnNvVm]$/.test(raw))
                continue;
            const nettoye = raw.replace(/%%/g, "\u0000")
                .replace(/%c/g, entree.name || "")
                .replace(/%[fFuUdDnNickvVm]/g, "")
                .replace(/\u0000/g, "%");
            if (nettoye !== "")
                liste.push(nettoye);
        }
        if (liste.length === 0) {
            entree.execute();
            return;
        }
        lancerAppli(liste, entree.workingDirectory || "");
    }

    function urlFichier(chemin) {
        if (!chemin)
            return "";
        const s = String(chemin);
        if (s.startsWith("file://"))
            return s;
        return "file://" + s.split("/").map(seg => encodeURIComponent(seg)).join("/");
    }

    readonly property bool generationPalette: procPalette.running
    property string _paletteEnAttente: ""
    property bool _paletteRelance: false

    // regroupe les changements rapprochés (curseur de contraste) ; ici pour survivre à la fermeture de Personnaliser
    function regenererPaletteBientot() {
        delaiPalette.restart();
    }

    Timer {
        id: delaiPalette
        interval: 350
        onTriggered: racine.regenererPalette("")
    }

    function regenererPalette(cheminFond) {
        Parametres.enregistrer();
        const cible = cheminFond ? String(cheminFond) : "";
        if (procPalette.running) {
            _paletteEnAttente = cible;
            _paletteRelance = true;
            return;
        }
        _lancerPalette(cible);
    }

    function _lancerPalette(cheminFond) {
        const cmd = [Quickshell.shellDir + "/bridge/couleurs.sh"];
        if (cheminFond)
            cmd.push(cheminFond);
        procPalette.command = cmd;
        procPalette.running = true;
    }

    Process {
        id: procPalette
        onExited: {
            Adaptatif.redemanderIcones();
            if (racine._paletteRelance) {
                const suivant = racine._paletteEnAttente;
                racine._paletteRelance = false;
                racine._paletteEnAttente = "";
                racine._lancerPalette(suivant);
            }
        }
    }

    property bool _boutonsRelance: false

    function appliquerBoutonsFenetre() {
        Parametres.enregistrer();
        if (procBoutons.running) {
            _boutonsRelance = true;
            return;
        }
        procBoutons.running = true;
    }

    Process {
        id: procBoutons
        command: [
            "sh", "-c",
            "python3 \"$HOME/.local/share/ui-styles/basti-shell-couleurs.py\" >/dev/null 2>&1"
            + " && dbus-send --session --dest=org.kde.KWin --type=method_call /KWin org.kde.KWin.reconfigure"
        ]
        onExited: {
            Adaptatif.redemanderIcones();
            if (racine._boutonsRelance) {
                racine._boutonsRelance = false;
                procBoutons.running = true;
            }
        }
    }

    function appliquerKwin() {
        timerKwin.restart();
    }

    Timer {
        id: timerKwin
        interval: 250
        onTriggered: {
            if (procKwin.running) {
                timerKwin.restart();
                return;
            }
            // entiers seulement : ces valeurs entrent dans une commande shell
            const r = Math.round(Number(Parametres.valeur("bordures.rayonFenetres")) || 0);
            const o = Math.round(Number(Parametres.valeur("bordures.ombreFenetres")) || 0);
            const c = Parametres.valeur("bordures.contourFenetres") ? 1 : 0;
            const k = "kwriteconfig6 --file kwinrc --group Round-Corners --key ";
            procKwin.command = ["bash", "-c", `${k}Size ${r}; ${k}InactiveCornerRadius ${r}; ${k}ShadowSize ${o}; ${k}OutlineThickness ${c}; `
                + "dbus-send --session --type=method_call --dest=org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect string:kwin4_effect_shapecorners"];
            procKwin.running = true;
        }
    }

    Process {
        id: procKwin
    }

    Connections {
        target: Kwin

        function onBasculer(nom) {
            racine.basculer(nom);
        }
    }

    IpcHandler {
        target: "panneaux"

        function basculer(nom: string): void {
            racine.basculer(nom);
        }

        function personnaliser(): void {
            racine.ouvrirPersonnaliser();
        }

        function onglet(nom: string): void {
            racine.ouvrirOnglet(nom);
        }
    }
}
