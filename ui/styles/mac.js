// macOS Tahoe : barre de menus transparente en haut, dock en verre flottant en bas
// (disposition reprise de macos-tahoe-liquid-kde : Launchpad | applis | trait | Téléchargements | corbeille)
panels().forEach(function (p) { p.remove(); });

// Barre de menus : Pomme | nom de l'appli | ses menus | … | icônes d'état | date et heure | Spotlight
var barre = new Panel;
barre.location = "top";
barre.height = 30;
barre.floating = false;
barre.lengthMode = "fill";
barre.hiding = "none";
toucheMeta(barre.addWidget("org.basti.menupomme"));   // touche Windows = menu Pomme ; il retire aussi le fond de la barre
barre.addWidget("org.basti.nomappli");                // nom de l'appli active en gras
barre.addWidget("org.kde.plasma.appmenu");
barre.addWidget("org.kde.plasma.panelspacer");

// Icônes d'état à la macOS : seulement son, Bluetooth, Wi-Fi, luminosité et batterie en vue, le reste dans la flèche
var etat = barre.addWidget("org.kde.plasma.systemtray");
etat.currentConfigGroup = ["General"];
etat.writeConfig("shownItems", ["org.kde.plasma.volume", "org.kde.plasma.bluetooth",
    "org.kde.plasma.networkmanagement", "org.kde.plasma.brightness", "org.kde.plasma.battery"]);
etat.writeConfig("iconSpacing", 3);

barre.addWidget("KdeControlStation");

var h = barre.addWidget("org.kde.plasma.digitalclock");
horloge(h, "ddd d MMM");
h.writeConfig("autoFontAndSize", false);
h.writeConfig("fontFamily", "SF Pro Text");
h.writeConfig("fontWeight", 500);
barre.addWidget("org.kde.milou");

// Dock : panneau flottant translucide, le thème Plasma Tahoe dessine le verre
var dock = new Panel;
dock.location = "bottom";
dock.height = 64;
dock.floating = true;
dock.lengthMode = "fit";
dock.alignment = "center";
dock.hiding = "none";   // toujours visible : les fenêtres agrandies s'arrêtent au-dessus, comme sur Mac
dock.opacity = "translucent";

var launchpad = dock.addWidget("org.kde.mac-tahoe-liquid-kde.launcher");   // Launchpad plein écran
launchpad.currentConfigGroup = ["General"];
launchpad.writeConfig("icon", "view-app-grid");

// Dock du dépôt macos-tahoe-liquid-kde (compilé dans ~/.local) : agrandissement au survol, rebond au
// lancement, pastilles ; gestionnaire de tâches standard si le module n'est pas chargé
var taches = dock.addWidget("org.kde.mac.tahoe.liquid.icontasks") || dock.addWidget("org.kde.plasma.icontasks");
lanceurs(taches);
taches.writeConfig("dockMagnification", 140);   // au-delà, l'icône grossie dépasse du panneau
taches.writeConfig("showOnlyCurrentDesktop", false);
taches.writeConfig("indicateAudioStreams", true);
taches.writeConfig("iconSpacing", 1);

// Après le trait : pile Téléchargements et corbeille, comme à droite du Dock macOS
dock.addWidget("org.basti.separateur");
var telechargements = dock.addWidget("org.kde.plasma.folder");
telechargements.currentConfigGroup = ["General"];
telechargements.writeConfig("url", "file://@HOME@/Downloads");
telechargements.writeConfig("useCustomIcon", true);
telechargements.writeConfig("icon", "folder-download");
telechargements.writeConfig("labelMode", 1);
dock.addWidget("org.kde.mac-tahoe-liquid-kde.trashcan");

