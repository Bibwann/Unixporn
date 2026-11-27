// Fedora : disposition d'origine du thème Breeze (barre en bas), applis épinglées et horloge 24 h
tousWidgets("org.kde.plasma.kickoff").forEach(toucheMeta);
tousWidgets("org.kde.plasma.icontasks").forEach(lanceurs);
tousWidgets("org.kde.plasma.digitalclock").forEach(function (w) {
    horloge(w, "dd/MM/yyyy");
    w.writeConfig("dateDisplayFormat", "BelowTime");
});
