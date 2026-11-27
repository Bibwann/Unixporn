// basti-shell : Plasma ne garde que le bureau (fond d'écran) ; barre, lanceur, tableau de bord,
// réglages et notifications sont dessinés par le shell Quickshell (~/.config/quickshell/basti-shell).
panels().forEach(function (p) { p.remove(); });
desktops().forEach(nettoyerBureau);
