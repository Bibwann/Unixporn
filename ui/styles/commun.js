// Fonctions communes aux dispositions (injectées avant <style>.js par la commande ui)

// Applis épinglées dans le dock / la barre des tâches
var LANCEURS = [
    "preferred://filemanager",
    "preferred://browser",
    "applications:org.kde.konsole.desktop",
    "applications:com.discordapp.Discord.desktop",
    "applications:org.kde.discover.desktop",
    "applications:systemsettings.desktop",
    "applications:potify.desktop"
];

function tousWidgets(type) {
    var trouves = [];
    panels().forEach(function (p) {
        p.widgets().forEach(function (w) { if (w.type == type) trouves.push(w); });
    });
    return trouves;
}

function lanceurs(w, enPlus) {   // enPlus : lanceurs propres au style, ajoutés à la fin
    w.currentConfigGroup = ["General"];
    w.writeConfig("launchers", LANCEURS.concat(enPlus || []));
}

// La touche Meta ouvre le widget qui porte le raccourci Alt+F1
function toucheMeta(w) {
    w.currentConfigGroup = ["Shortcuts"];
    w.writeConfig("global", "Alt+F1");
}

function horloge(w, formatDate) {
    w.currentConfigGroup = ["Appearance"];
    w.writeConfig("use24hFormat", 2);
    w.writeConfig("showDate", true);
    w.writeConfig("dateDisplayFormat", "BesideTime");
    w.writeConfig("dateFormat", "custom");
    w.writeConfig("customDateFormat", formatDate);
}

// Retire les widgets de bureau posés par les styles (horloge, visualiseur, courbes) pour ne pas les laisser à un autre style
function nettoyerBureau(d) {
    var types = ["org.kde.plasma.digitalclock", "org.kde.plasma.systemmonitor.cpu",
                 "org.kde.plasma.systemmonitor.memory"];
    d.widgets().forEach(function (w) { if (types.indexOf(w.type) >= 0) w.remove(); });
}
