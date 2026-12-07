pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.modules.notifications

// Tout ce qui peut vivre dans une bulle : ce qu'elle montre, ce que fait un clic, ce que fait la molette.
Singleton {
    id: racine

    readonly property var entrees: [
        { "type": "cpu", "groupe": "Infos", "nom": "Processeur", "icone": "memory", "taille": 136, "mesure": true },
        { "type": "memoire", "groupe": "Infos", "nom": "Mémoire", "icone": "memory_alt", "taille": 114, "mesure": true },
        { "type": "temperature", "groupe": "Infos", "nom": "Température", "icone": "thermostat", "taille": 92, "mesure": true },
        { "type": "disque", "groupe": "Infos", "nom": "Disque", "icone": "hard_drive", "taille": 100, "mesure": true },
        { "type": "gourmande", "groupe": "Infos", "nom": "Appli gourmande", "icone": "apps", "taille": 112, "mesure": true },
        { "type": "batterie", "groupe": "Infos", "nom": "Batterie", "icone": "battery_full", "taille": 90 },
        { "type": "energie", "groupe": "Infos", "nom": "Énergie", "icone": "bolt", "taille": 150 },
        { "type": "souris", "groupe": "Infos", "nom": "Souris et accessoires", "icone": "mouse", "taille": 90 },
        { "type": "heure", "groupe": "Infos", "nom": "Heure", "icone": "schedule", "taille": 160 },
        { "type": "calendrier", "groupe": "Infos", "nom": "Calendrier", "icone": "calendar_month", "taille": 200 },
        { "type": "volume", "groupe": "Son et écran", "nom": "Volume", "icone": "volume_up", "taille": 96 },
        { "type": "micro", "groupe": "Son et écran", "nom": "Micro", "icone": "mic", "taille": 80 },
        { "type": "luminosite", "groupe": "Son et écran", "nom": "Luminosité", "icone": "brightness_6", "taille": 96 },
        { "type": "lecture", "groupe": "Son et écran", "nom": "Lecture", "icone": "play_arrow", "taille": 150 },
        { "type": "wifi", "groupe": "Bascules", "nom": "Wi-Fi", "icone": "wifi", "taille": 80 },
        { "type": "bluetooth", "groupe": "Bascules", "nom": "Bluetooth", "icone": "bluetooth", "taille": 80 },
        { "type": "silence", "groupe": "Bascules", "nom": "Ne pas déranger", "icone": "notifications_off", "taille": 80 },
        { "type": "cafeine", "groupe": "Bascules", "nom": "Caféine", "icone": "coffee", "taille": 80 },
        { "type": "avion", "groupe": "Bascules", "nom": "Mode avion", "icone": "flight", "taille": 80 },
        { "type": "apercu", "groupe": "Raccourcis", "nom": "Vue d'ensemble", "legende": "aperçu", "icone": "view_cozy", "taille": 80, "commande": Etat.commandeApercu },
        { "type": "lanceur", "groupe": "Raccourcis", "nom": "Applications", "icone": "apps", "taille": 80 },
        { "type": "capture", "groupe": "Raccourcis", "nom": "Capture", "icone": "screenshot_region", "taille": 80 },
        { "type": "pressepapiers", "groupe": "Raccourcis", "nom": "Presse-papiers", "icone": "content_paste", "taille": 80 },
        { "type": "personnaliser", "groupe": "Raccourcis", "nom": "Personnaliser", "icone": "palette", "taille": 80 },
        { "type": "terminal", "groupe": "Raccourcis", "nom": "Terminal", "icone": "terminal", "taille": 280 },
        { "type": "parametres", "groupe": "Raccourcis", "nom": "Paramètres", "icone": "settings", "taille": 80, "commande": ["systemsettings"] },
        { "type": "deconnexion", "groupe": "Alimentation", "nom": "Déconnexion", "icone": "logout", "taille": 80, "confirmer": true,
          "commande": ["dbus-send", "--session", "--dest=org.kde.Shutdown", "--type=method_call", "/Shutdown", "org.kde.Shutdown.logout"] },
        { "type": "verrouiller", "groupe": "Alimentation", "nom": "Verrouiller", "icone": "lock", "taille": 80, "commande": ["loginctl", "lock-session"] },
        { "type": "veille", "groupe": "Alimentation", "nom": "Veille", "icone": "bedtime", "taille": 80, "commande": ["systemctl", "suspend"], "confirmer": true },
        { "type": "redemarrer", "groupe": "Alimentation", "nom": "Redémarrer", "icone": "restart_alt", "taille": 80, "commande": ["systemctl", "reboot"], "confirmer": true },
        { "type": "eteindre", "groupe": "Alimentation", "nom": "Éteindre", "icone": "power_settings_new", "taille": 90, "commande": ["systemctl", "poweroff"], "confirmer": true }
    ]

    function entree(type) {
        return entrees.find(e => e.type === type) ?? entrees[0];
    }

    readonly property var batterie: UPower.displayDevice
    readonly property bool aBatterie: batterie?.isLaptopBattery ?? false
    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property var entreeSon: Pipewire.defaultAudioSource
    readonly property var adaptateur: Bluetooth.defaultAdapter
    readonly property var lecteur: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values.find(p => p.canTogglePlaying) ?? null

    PwObjectTracker {
        objects: Flottants.bulles.indexOf("volume") >= 0 || Flottants.bulles.indexOf("micro") >= 0
            ? [racine.sortie, racine.entreeSon].filter(o => o) : []
    }

    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }
    readonly property date maintenant: horloge.date

    // ——— luminosité : brightnessctl, relue quand le clavier la change ———
    property real luminosite: -1
    property real luminositeEnvoyee: -1

    function lireLuminosite() {
        if (Flottants.bulles.indexOf("luminosite") >= 0 && !ecrire.running)
            lire.running = true;
    }

    // une écriture à la fois ; la dernière valeur demandée part dès que la précédente est finie
    function envoyerLuminosite() {
        if (ecrire.running || !isFinite(luminosite))
            return;
        luminositeEnvoyee = luminosite;
        ecrire.command = ["brightnessctl", "-c", "backlight", "set", Math.max(1, Math.round(luminosite * 100)) + "%"];
        ecrire.running = true;
    }

    Process {
        id: lire
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const champs = text.trim().split(",");
                const lu = parseInt(champs[3]) / 100;
                if (champs.length >= 5 && isFinite(lu))   // NaN !== NaN relancerait l'écriture sans fin
                    racine.luminosite = lu;
            }
        }
    }

    Process {
        id: ecrire
        onExited: {
            if (racine.luminositeEnvoyee !== racine.luminosite)
                racine.envoyerLuminosite();
        }
    }

    Component.onCompleted: lireLuminosite()
    Connections {
        target: Flottants
        function onBullesChanged() { racine.lireLuminosite(); }
    }
    Connections {
        target: Kwin
        function onOsd(icone, valeur) {
            if (icone === "brightness_6" && isFinite(valeur))
                racine.luminosite = valeur;
        }
    }

    readonly property string pochette: lecteur?.trackArtUrl ?? ""

    // la position d'un morceau ne se signale pas seule : relue tant que sa bulle existe et que ça joue
    Timer {
        interval: 5000
        repeat: true
        running: Flottants.bulles.indexOf("lecture") >= 0 && (racine.lecteur?.isPlaying ?? false) && !Kwin.verrouille
        onTriggered: {
            racine.lecteur.positionChanged();
            if (racine.decalage !== 0)
                recalage.restart();
        }
    }

    // Au changement de morceau, un lecteur web donne encore l'ancienne position : Quickshell la garde. On la relit
    // un instant plus tard et on retient l'écart, jusqu'à ce que lecture ou pause la fasse redemander.
    property real decalage: 0

    function positionDe(p) {
        return p === lecteur ? Math.max(0, p.position - decalage) : p?.position ?? 0;
    }

    Connections {
        target: racine.lecteur
        function onPostTrackChanged() { recalage.restart(); }
        function onPlaybackStateChanged() { racine.decalage = 0; }
    }
    onLecteurChanged: decalage = 0

    Timer {
        id: recalage
        interval: 1500
        onTriggered: {
            if (!racine.lecteur || relecture.running)
                return;
            relecture.command = ["busctl", "--user", "get-property", racine.lecteur.dbusName,
                "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "Position"];
            relecture.running = true;
        }
    }

    Process {
        id: relecture
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/^x (\d+)/);
                if (!m || !racine.lecteur)
                    return;
                const ecart = racine.lecteur.position - Number(m[1]) / 1000000;
                racine.decalage = Math.abs(ecart) > 3 ? ecart : 0;
                racine.lecteur.positionChanged();
            }
        }
    }

    // ——— confirmation des gestes qui coupent la session : deux clics en moins de quatre secondes ———
    property string aConfirmer: ""

    Timer {
        id: oubli
        interval: 4000
        onTriggered: racine.aConfirmer = ""
    }

    function volumeDe(noeud) {
        return noeud?.audio?.volume ?? 0;
    }

    function vue(icone, valeur, legende, part, teinte) {
        return { "icone": icone, "valeur": valeur, "legende": legende, "part": part, "teinte": teinte };
    }

    function bascule(icone, legende, actif) {
        return vue(icone, "", legende, actif ? 1 : -1, actif ? Theme.primary : Theme.texteSecondaire);
    }

    function montrer(type) {
        const e = entree(type), m = Mesures.memoire, s = Mesures.stockage, g = Mesures.gourmandes[0];
        switch (type) {
        case "cpu":
            return vue(e.icone, Mesures.prete ? Math.round(Mesures.cpu * 100) + " %" : "…", "processeur", Mesures.cpu, Mesures.cpu > 0.85 ? Theme.error : Theme.primary);
        case "memoire":
            return vue(e.icone, Mesures.gio(m.pris) + " Gio", "sur " + Mesures.gio(m.total), m.total > 0 ? m.pris / m.total : 0, Theme.secondary);
        case "temperature":
            return vue(e.icone, Math.round(Mesures.temperature) + "°", "", Math.min(1, Mesures.temperature / 100), Mesures.temperature >= 85 ? Theme.error : Theme.tertiary);
        case "disque":
            return vue(e.icone, Math.round((s.total - s.pris) / 1048576) + " Gio", "libres", s.total > 0 ? s.pris / s.total : 0, Theme.tertiary);
        case "gourmande":
            return vue(e.icone, g ? g.nom : "…", g ? Mesures.gio(g.kio) + " Gio" : "", -1, Theme.secondary);
        case "batterie":
            return vue(batterie?.state === UPowerDeviceState.Charging ? "battery_charging_full" : e.icone,
                Math.round((batterie?.percentage ?? 0) * 100) + " %", "batterie", batterie?.percentage ?? 0, Theme.primary);
        case "energie":         // dessinée à part (Energie.qml) ; la part sert à son anneau
            return vue("", "", "", batterie?.percentage ?? 0, Theme.primary);
        case "souris": {
            const p = Batterie.peripheriques[0];
            return p ? vue(Batterie.iconesPeripherique[p.type] ?? e.icone, Math.round(p.percentage * 100) + " %", p.model || "accessoire", p.percentage, Theme.primary)
                : vue(e.icone, "", "aucun appareil", -1, Theme.texteSecondaire);
        }
        case "heure":
        case "calendrier":      // dessinées à part (modules/bulles)
        case "terminal":
            return vue("", "", "", -1, Theme.primary);
        case "volume": {
            const muet = sortie?.audio?.muted ?? false;
            return vue(muet ? "volume_off" : e.icone, Math.round(volumeDe(sortie) * 100) + " %", "volume", muet ? 0 : volumeDe(sortie), Theme.primary);
        }
        case "micro":
            return bascule((entreeSon?.audio?.muted ?? true) ? "mic_off" : "mic", "micro", !(entreeSon?.audio?.muted ?? true));
        case "luminosite":
            return vue(e.icone, luminosite >= 0 ? Math.round(luminosite * 100) + " %" : "…", "écran", luminosite, Theme.tertiary);
        case "lecture":
            return vue(lecteur?.isPlaying ? "pause" : "play_arrow", "", lecteur?.trackTitle || "rien en lecture",
                lecteur && lecteur.length > 0 ? Math.min(1, positionDe(lecteur) / lecteur.length) : -1, lecteur ? Theme.primary : Theme.texteSecondaire);
        case "wifi":
            return bascule(Networking.wifiEnabled ? "wifi" : "wifi_off", "Wi-Fi", Networking.wifiEnabled);
        case "bluetooth":
            return bascule(adaptateur?.enabled ? "bluetooth" : "bluetooth_disabled", "Bluetooth", adaptateur?.enabled ?? false);
        case "silence":
            return bascule(e.icone, "silence", Notifs.nePasDeranger);
        case "cafeine":
            return bascule(e.icone, "caféine", Etat.cafeine);
        case "avion":
            return bascule(e.icone, "avion", Etat.modeAvion);
        default:
            if (aConfirmer === type)
                return vue(e.icone, "", "encore ?", 1, Theme.error);
            return vue(e.icone, "", e.legende ?? e.nom.toLowerCase(), -1, e.confirmer ? Theme.error : Theme.primary);
        }
    }

    function actionner(type) {
        const e = entree(type);
        if (e.commande) {
            if (e.confirmer && aConfirmer !== type) {
                aConfirmer = type;
                oubli.restart();
                return;
            }
            aConfirmer = "";
            Quickshell.execDetached(e.commande);
            return;
        }
        switch (type) {
        case "volume":
            if (sortie?.audio)
                sortie.audio.muted = !sortie.audio.muted;
            break;
        case "micro":
            if (entreeSon?.audio)
                entreeSon.audio.muted = !entreeSon.audio.muted;
            break;
        case "lecture":
            lecteur?.togglePlaying();
            break;
        case "wifi":
            Networking.wifiEnabled = !Networking.wifiEnabled;
            break;
        case "bluetooth":
            if (adaptateur)
                adaptateur.enabled = !adaptateur.enabled;
            break;
        case "silence":
            Notifs.basculerNePasDeranger();
            break;
        case "cafeine":
            Etat.cafeine ? Etat.couperCafeine() : Etat.activerCafeine(0);
            break;
        case "avion":
            Etat.basculerAvion();
            break;
        case "souris":
            Etat.basculer("reglages");
            break;
        case "lanceur":
        case "capture":
        case "pressepapiers":
        case "personnaliser":
            Etat.basculer(type);
            break;
        case "energie":        // ses propres boutons
        case "luminosite":     // se règle seulement
        case "terminal":       // terminal interactif dans sa bulle
            break;
        default:        // les bulles d'information ouvrent le tableau de bord
            Etat.basculer("tableau");
        }
    }

    // les bulles qui se règlent : une valeur de 0 à 1
    function reglable(type) {
        return type === "volume" ? !!sortie?.audio : type === "luminosite" && luminosite >= 0;
    }

    function niveau(type) {
        return type === "volume" ? volumeDe(sortie) : luminosite;
    }

    function fixer(type, v) {
        if (!reglable(type))
            return;
        if (type === "volume") {
            sortie.audio.muted = false;
            sortie.audio.volume = Math.max(0, Math.min(1, v));
        } else {
            luminosite = Math.max(0.01, Math.min(1, v));
            envoyerLuminosite();
        }
    }

    // un cran de molette : +1 ou -1
    function molette(type, sens) {
        if (reglable(type)) {
            fixer(type, niveau(type) + sens * 0.05);
        } else if (type === "lecture" && lecteur) {
            sens > 0 ? lecteur.next() : lecteur.previous();
        }
    }
}
