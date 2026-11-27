// Caelestia (imitation fidèle d'après le code du shell) : barre verticale de 60 px à gauche, opaque, collée au bord.
// Ordre des entrées par défaut du shell : logo, bureaux, (espace), fenêtre active, (espace), zone d'état, heure, icônes d'état, alimentation.
// Logo + bureaux + fenêtre active, heure et alimentation = widget maison org.basti.caelestiabar ; zone d'état = vrai tray Plasma.
// Seuls les panneaux sont refaits : bureau, icônes et dossiers ne bougent pas.
panels().forEach(function (p) { p.remove(); });

var barre = new Panel;
barre.location = "left";
barre.height = 60;
barre.floating = false;
barre.lengthMode = "fill";
barre.hiding = "none";
barre.opacity = "opaque";

function partie(nom) {
    var w = barre.addWidget("org.basti.caelestiabar");
    w.currentConfigGroup = ["General"];
    w.writeConfig("part", nom);
    return w;
}

partie("top");      // logo, bureaux, fenêtre active (remplit la hauteur)
partie("clock");    // heure empilée en tertiary

var etat = barre.addWidget("org.kde.plasma.systemtray");   // icônes d'état : Wi-Fi, Bluetooth, batterie (le reste dans la flèche)
etat.currentConfigGroup = ["General"];
etat.writeConfig("shownItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.bluetooth", "org.kde.plasma.battery"]);
etat.writeConfig("iconSpacing", 2);

partie("power");    // bouton alimentation
