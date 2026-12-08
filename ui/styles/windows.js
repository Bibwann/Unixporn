// Windows 11 : Plasma ne garde que le bureau ; barre des tâches, Démarrer et notifications sont dessinés
// par le shell Quickshell du style (~/.config/quickshell/basti-windows).
panels().forEach(function (p) { p.remove(); });
desktops().forEach(nettoyerBureau);
