pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.services

Singleton {
    id: racine

    readonly property bool nePasDeranger: Parametres.valeur("notifications.nePasDeranger")

    function basculerNePasDeranger() {
        Parametres.ecrire("notifications.nePasDeranger", !nePasDeranger);
    }
    readonly property var liste: serveur.trackedNotifications
    property int nonLues: 0
    property var horodatages: ({})
    property var appMuettes: ({})

    signal recue(var notification)

    function basculerSourdine(app) {
        if (!app)
            return;
        const m = Object.assign({}, appMuettes);
        if (m[app])
            delete m[app];
        else
            m[app] = true;
        appMuettes = m;
    }

    function estMuette(app) {
        return !!(app && appMuettes[app]);
    }

    // fait réévaluer « il y a N min » chaque minute
    SystemClock {
        id: minute
        precision: SystemClock.Minutes
    }

    function tempsRelatif(id) {
        void minute.date;
        const ts = horodatages[id];
        if (!ts)
            return "";
        const s = Math.max(0, Math.floor((Date.now() - ts) / 1000));
        if (s < 45) return "À l'instant";
        const m = Math.floor(s / 60);
        if (m < 60) return "Il y a " + m + " min";
        const h = Math.floor(m / 60);
        return "Il y a " + h + " h";
    }

    // Échappe & < > hors balises freedesktop autorisées (b, i, u, a, br) avant Text.StyledText
    function texteSur(brut) {
        if (!brut)
            return "";
        // les applis KDE enveloppent leur texte dans des balises Qt (<html>, <tt>…)
        const s = String(brut).replace(/<\/?(?:html|qt|tt|nobr|span|p)\b[^>]*>/gi, "");
        return s.replace(/&(?!(?:amp|lt|gt|quot|apos|#\d+|#x[0-9a-fA-F]+);)/g, "&amp;")
            .replace(/<(\/?(?:b|i|u|br|a(?:\s+href="https?:[^"]*")?)\s*\/?)>|(<)|(>)/gi, (m, ok, lt, gt) => {
                if (ok) return "<" + ok + ">";
                if (lt) return "&lt;";
                return "&gt;";
            });
    }

    function extraireCode2FA(resume, corps) {
        const texte = (resume || "") + " " + (corps || "");
        if (!/(code|otp|v[eé]rif|2fa|auth|connexion|login|pin|s[eé]curit)/i.test(texte))
            return "";
        const m = texte.match(/\b(\d{6}|\d{3}[-\s]\d{3})\b/);
        return m ? m[1].replace(/[-\s]/g, "") : "";
    }

    function recompter() {
        let n = 0;
        for (const notif of serveur.trackedNotifications.values)
            if (!lues[notif.id])
                n++;
        nonLues = n;
    }

    function toutMarquerLu() {
        const m = {};
        for (const notif of serveur.trackedNotifications.values)
            m[notif.id] = true;
        lues = m;
        recompter();
    }

    function toutEffacer() {
        for (const notif of [...serveur.trackedNotifications.values])
            notif.dismiss();
    }

    function trouver(id) {
        for (const notif of serveur.trackedNotifications.values)
            if (notif.id === id)
                return notif;
        return null;
    }

    property var lues: ({})

    NotificationServer {
        id: serveur

        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true

        onNotification: notif => {
            notif.tracked = true;
            const h = Object.assign({}, racine.horodatages);
            h[notif.id] = Date.now();
            racine.horodatages = h;
            racine.recompter();
            // conservée d'avant un rechargement du shell : déjà montrée, pas de nouvelle bulle
            if (notif.lastGeneration)
                return;
            const critique = notif.urgency === 2;
            if (critique || (!racine.nePasDeranger && !racine.estMuette(notif.appName))) {
                if (Parametres.valeur("notifications.son"))
                    Quickshell.execDetached(["canberra-gtk-play", "-i", critique ? "dialog-warning" : "message-new-instant"]);
                racine.recue(notif);
            }
        }
    }

    Connections {
        target: serveur.trackedNotifications

        function onValuesChanged() {
            racine.recompter();
        }
    }
}
