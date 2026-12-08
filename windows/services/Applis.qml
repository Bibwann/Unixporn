pragma Singleton

import QtQuick
import Quickshell

// Lance une appli hors du cgroup de basti-windows.service, chacune dans son propre scope systemd (comme basti-shell) :
// avec entree.execute(), l'appli resterait dans l'unité, et l'arrêt du shell (changement de style par `ui`)
// la tuerait, elle et la commande `ui` elle-même si elle a été lancée d'ici.
Singleton {
    function lancer(entree) {
        if (!entree)
            return;
        const liste = entree.runInTerminal ? ["basti-term", "--"] : [];
        for (let i = 0; i < (entree.command ?? []).length; i++) {
            const brut = String(entree.command[i]);
            if ((brut === "--icon" || brut === "-icon") && String(entree.command[i + 1]) === "%i") {
                i++;
                continue;
            }
            if (/^%[fFuUdDnNvVmik]$/.test(brut))
                continue;
            const nettoye = brut.replace(/%%/g, "\u0000").replace(/%c/g, entree.name || "")
                .replace(/%[fFuUdDnNickvVm]/g, "").replace(/\u0000/g, "%");
            if (nettoye !== "")
                liste.push(nettoye);
        }
        if (liste.length === 0)
            return;
        const args = ["systemd-run", "--user", "--scope", "--collect", "--quiet", "--slice=app.slice", "--expand-environment=no"];
        if (String(entree.workingDirectory ?? "").startsWith("/"))
            args.push("--working-directory=" + entree.workingDirectory);
        args.push("--", "env", "-u", "QSG_RENDER_LOOP", "-u", "MALLOC_ARENA_MAX", "--", ...liste);
        Quickshell.execDetached(args);
    }

    function ouvrir(chemin) {   // fichier récent : l'appli qui l'ouvre a aussi son propre scope
        executer(["xdg-open", chemin]);
    }

    function executer(commande) {
        Quickshell.execDetached(["systemd-run", "--user", "--scope", "--collect", "--quiet", "--slice=app.slice", "--", ...commande]);
    }
}
