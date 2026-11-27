pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: racine

    property bool nePasDeranger: false
    readonly property var liste: serveur.trackedNotifications
    property int nonLues: 0

    signal recue(var notification)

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

        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true

        onNotification: notif => {
            notif.tracked = true;
            racine.recompter();
            if (!racine.nePasDeranger)
                racine.recue(notif);
        }
    }

    Connections {
        target: serveur.trackedNotifications

        function onValuesChanged() {
            racine.recompter();
        }
    }
}
