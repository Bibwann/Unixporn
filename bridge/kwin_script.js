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

function envoyerMaintenant() {
    var fenetres = workspace.windowList()
        .filter(function (w) { return w.normalWindow && !w.skipTaskbar; })
        .map(fenetre);
    var etat = {
        type: "etat",
        bureau: workspace.currentDesktop.id,
        bureaux: workspace.desktops.map(function (d) { return { id: d.id, nom: d.name }; }),
        fenetres: fenetres
    };
    callDBus("org.basti.shell", "/Shell", "org.basti.shell", "Etat", JSON.stringify(etat));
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
