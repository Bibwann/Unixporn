// Chargé dans KWin par pont.py : envoie l'état des bureaux et des fenêtres au pont à chaque changement.
function fenetre(w) {
    return {
        id: w.internalId.toString(),
        titre: w.caption,
        classe: w.resourceClass,
        appli: w.desktopFileName,
        reduite: w.minimized,
        active: w === workspace.activeWindow,
        bureaux: w.desktops.map(function (d) { return d.id; }),
        x: w.frameGeometry.x, y: w.frameGeometry.y,
        largeur: w.frameGeometry.width, hauteur: w.frameGeometry.height,
        pleinEcran: w.fullScreen,
        pid: w.pid,
        dessus: w.keepAbove,
        agrandissable: w.maximizable,
        ecran: w.output ? w.output.name : ""
    };
}

// regroupe les rafales (déplacement, redimensionnement) en un envoi toutes les 60 ms
var minuteur = new QTimer();
minuteur.singleShot = true;
minuteur.interval = 60;
minuteur.timeout.connect(envoyerMaintenant);

function envoyer() {
    if (!minuteur.active)
        minuteur.start();
}

var dernierEnvoye = "";

function envoyerMaintenant() {
    var fenetres = workspace.windowList()
        .filter(function (w) {
            // les surfaces du shell lui-même (classe quickshell, sans titre) ne sont pas des tâches
            return w.normalWindow && !w.skipTaskbar && !(w.resourceClass == "quickshell" && w.caption == "");
        })
        .map(fenetre);
    var etat = {
        type: "etat",
        bureau: workspace.currentDesktop.id,
        bureaux: workspace.desktops.map(function (d) { return { id: d.id, nom: d.name }; }),
        fenetres: fenetres
    };
    var payload = JSON.stringify(etat);
    if (payload === dernierEnvoye)
        return;
    dernierEnvoye = payload;
    callDBus("org.basti.shell", "/Shell", "org.basti.shell", "Etat", payload);
}

function suivre(w) {
    w.captionChanged.connect(envoyer);
    w.minimizedChanged.connect(envoyer);
    w.desktopsChanged.connect(envoyer);
    w.frameGeometryChanged.connect(envoyer);
    w.fullScreenChanged.connect(envoyer);
}

workspace.windowList().forEach(suivre);
workspace.windowAdded.connect(function (w) { suivre(w); envoyer(); });
workspace.windowRemoved.connect(envoyer);
workspace.windowActivated.connect(envoyer);
workspace.currentDesktopChanged.connect(envoyer);
workspace.desktopsChanged.connect(envoyer);
envoyerMaintenant();

// Raccourcis globaux de basti-shell (modifiables dans Paramètres système → Raccourcis → KWin)
function panneau(nom) {
    return function () { callDBus("org.basti.shell", "/Shell", "org.basti.shell", "Basculer", nom); };
}
registerShortcut("basti-shell : lanceur", "basti-shell : lanceur d'applications", "Meta+Space", panneau("lanceur"));
registerShortcut("basti-shell : tableau", "basti-shell : tableau de bord", "Meta+A", panneau("tableau"));
registerShortcut("basti-shell : reglages", "basti-shell : réglages rapides et notifications", "Meta+N", panneau("reglages"));
registerShortcut("basti-shell : personnaliser", "basti-shell : personnaliser", "Meta+,", panneau("personnaliser"));

registerShortcut("basti-shell : fermer", "basti-shell : fermer la fenêtre", "Meta+Q", function () {
    if (workspace.activeWindow)
        workspace.activeWindow.closeWindow();
});
registerShortcut("basti-shell : nouveau bureau", "basti-shell : nouveau bureau", "Meta+Ctrl+N", function () {
    workspace.createDesktop(workspace.desktops.length, "");
    workspace.currentDesktop = workspace.desktops[workspace.desktops.length - 1];
});
registerShortcut("basti-shell : fermer le bureau", "basti-shell : supprimer le bureau courant", "Meta+Ctrl+W", function () {
    if (workspace.desktops.length > 1)
        workspace.removeDesktop(workspace.currentDesktop);
});

function versBureau(n) {
    return function () {
        if (n < workspace.desktops.length)
            workspace.currentDesktop = workspace.desktops[n];
    };
}
function envoyerAuBureau(n) {
    return function () {
        var w = workspace.activeWindow;
        if (!w || n >= workspace.desktops.length)
            return;
        w.desktops = [workspace.desktops[n]];
        workspace.currentDesktop = workspace.desktops[n];
    };
}
for (var n = 0; n < 9; n++) {
    registerShortcut("basti-shell : bureau " + (n + 1), "basti-shell : aller au bureau " + (n + 1),
                     "Meta+" + (n + 1), versBureau(n));
    registerShortcut("basti-shell : fenetre vers bureau " + (n + 1), "basti-shell : envoyer la fenêtre au bureau " + (n + 1),
                     "Meta+Shift+" + (n + 1), envoyerAuBureau(n));
}
