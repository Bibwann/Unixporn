// Chargé dans KWin par basti-pont : envoie l'état des bureaux et des fenêtres au pont à chaque changement.
function estTache(w) {
    return w && w.normalWindow && !w.skipTaskbar && !(w.resourceClass == "quickshell" && w.caption == "");
}

function fenetre(w) {
    var origineY = (w.output && w.output.geometry) ? w.output.geometry.y : 0;
    var yRelatif = Math.min(Math.round(w.frameGeometry.y - origineY), 140);
    var hauteurEcran = (w.output && w.output.geometry) ? w.output.geometry.height : workspace.virtualScreenSize.height;
    var ecartBas = Math.min(Math.round(origineY + hauteurEcran - w.frameGeometry.y - w.frameGeometry.height), 140);
    return {
        id: w.internalId.toString(),
        titre: w.caption,
        classe: w.resourceClass,
        appli: w.desktopFileName,
        reduite: w.minimized,
        active: w === workspace.activeWindow,
        bureaux: w.desktops ? w.desktops.map(function (d) { return d.id; }) : [],
        y: yRelatif,
        bas: ecartBas,
        pleinEcran: w.fullScreen,
        translucide: w.opacity < 0.99,
        // cache le fond : toute la largeur et toute la hauteur moins la barre
        couvre: !!(w.output && w.frameGeometry.width >= w.output.geometry.width - 16
            && w.frameGeometry.height >= w.output.geometry.height - 96),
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

// Part de l'écran principal cachée par des fenêtres opaques, estimée sur une grille de points.
function bureauCouvert() {
    var ecran = workspace.screens[0];
    if (!ecran)
        return false;
    var g = ecran.geometry;
    var courant = workspace.currentDesktop;
    var cadres = workspace.windowList().filter(function (w) {
        return w.normalWindow && !w.minimized && w.opacity >= 0.99
            && !(w.resourceClass == "quickshell" && w.caption == "")
            && (w.desktops.length === 0 || w.desktops.some(function (d) { return courant && d.id === courant.id; }));
    }).map(function (w) { return w.frameGeometry; });
    var colonnes = 16, lignes = 10, caches = 0;
    for (var i = 0; i < colonnes; i++) {
        for (var j = 0; j < lignes; j++) {
            var x = g.x + (i + 0.5) * g.width / colonnes;
            var y = g.y + (j + 0.5) * g.height / lignes;
            if (cadres.some(function (c) { return x >= c.x && x < c.x + c.width && y >= c.y && y < c.y + c.height; }))
                caches++;
        }
    }
    return caches >= 0.85 * colonnes * lignes;
}

var dernierEnvoye = "";

function envoyerMaintenant() {
    var fenetres = workspace.windowList()
        .filter(estTache)
        .map(fenetre);
    var bureauActuel = workspace.currentDesktop ? workspace.currentDesktop.id : "";
    var etat = {
        type: "etat",
        bureau: bureauActuel,
        bureauCouvert: bureauCouvert(),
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
    if (!w || !w.normalWindow || (w.resourceClass == "quickshell" && w.caption == ""))
        return;
    w.captionChanged.connect(envoyer);
    w.minimizedChanged.connect(envoyer);
    w.desktopsChanged.connect(envoyer);
    w.frameGeometryChanged.connect(envoyer);
    w.fullScreenChanged.connect(envoyer);
    w.opacityChanged.connect(envoyer);
    if (w.keepAboveChanged)
        w.keepAboveChanged.connect(envoyer);
    if (w.skipTaskbarChanged)
        w.skipTaskbarChanged.connect(envoyer);
    if (w.outputChanged)
        w.outputChanged.connect(envoyer);
}

workspace.windowList().forEach(suivre);
workspace.windowAdded.connect(function (w) { suivre(w); envoyer(); });
workspace.windowRemoved.connect(envoyer);
workspace.windowActivated.connect(envoyer);
workspace.currentDesktopChanged.connect(envoyer);
workspace.desktopsChanged.connect(envoyer);
if (workspace.screensChanged)
    workspace.screensChanged.connect(envoyer);
envoyerMaintenant();

// Raccourcis globaux de basti-shell (modifiables dans Paramètres système → Raccourcis → KWin)
function panneau(nom) {
    return function () { callDBus("org.basti.shell", "/Shell", "org.basti.shell", "Basculer", nom); };
}
registerShortcut("basti-shell : lanceur", "basti-shell : lanceur d'applications", "Meta+Space", panneau("lanceur"));
registerShortcut("basti-shell : tableau", "basti-shell : tableau de bord", "Meta+A", panneau("tableau"));
registerShortcut("basti-shell : reglages", "basti-shell : réglages rapides et notifications", "Meta+N", panneau("reglages"));
registerShortcut("basti-shell : personnaliser", "basti-shell : personnaliser", "Meta+,", panneau("personnaliser"));
registerShortcut("basti-shell : presse-papiers", "basti-shell : historique du presse-papiers", "Meta+V", panneau("pressepapiers"));
registerShortcut("basti-shell : capture", "basti-shell : capture d'écran rapide", "Meta+Shift+S", panneau("capture"));

// la touche Copilot envoie Meta+Maj+KEY_PROG3, que Qt nomme « Launch (3) »
registerShortcut("basti-shell : copilot", "basti-shell : touche Copilot", "Meta+Shift+Launch (3)", panneau("copilot"));
registerShortcut("basti-shell : fermer", "basti-shell : fermer la fenêtre", "Meta+Q", function () {
    var w = workspace.activeWindow;
    if (w && w.normalWindow && !(w.resourceClass == "quickshell" && w.caption == ""))
        w.closeWindow();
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
        if (!estTache(w) || n >= workspace.desktops.length)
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
