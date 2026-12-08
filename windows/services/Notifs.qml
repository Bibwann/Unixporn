pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Serveur de notifications du style Windows : sans lui, les applis (Brave) plantent en envoyant une notification.
Singleton {
    id: racine

    readonly property var liste: serveur.trackedNotifications
    property bool nePasDeranger: false
    property var horodatages: ({})

    signal recue(var notification)

    function heure(id) {
        const ts = horodatages[id];
        return ts ? Qt.formatTime(new Date(ts), "hh:mm") : "";
    }

    // échappe & < > hors balises freedesktop autorisées (b, i, u, a, br) avant Text.StyledText
    function texteSur(brut) {
        if (!brut)
            return "";
        const s = String(brut).replace(/<\/?(?:html|qt|tt|nobr|span|p)\b[^>]*>/gi, "");
        return s.replace(/&(?!(?:amp|lt|gt|quot|apos|#\d+|#x[0-9a-fA-F]+);)/g, "&amp;")
            .replace(/<(\/?(?:b|i|u|br|a(?:\s+href="https?:[^"]*")?)\s*\/?)>|(<)|(>)/gi, (m, ok, lt, gt) => {
                if (ok) return "<" + ok + ">";
                if (lt) return "&lt;";
                return "&gt;";
            });
    }

    function toutEffacer() {
        for (const notif of [...serveur.trackedNotifications.values])
            notif.dismiss();
    }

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
            if (!notif.lastGeneration && (notif.urgency === 2 || !racine.nePasDeranger))
                racine.recue(notif);
        }
    }
}
