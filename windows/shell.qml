import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.barre
import qs.demarrer
import qs.notifications
import qs.bureau
import qs.rapides
import qs.parametres

// Style Windows 11 du bureau : shell Quickshell par-dessus KWin, lancé par basti-windows.service (`ui windows`).
ShellRoot {
    Connections {
        target: Kwin
        function onBasculer(panneau) {
            if (panneau === "personnaliser")   // raccourci du pont posé sur Win+X par `ui windows`
                return Panneaux.menuWinX();
            const nom = { lanceur: "demarrer", tableau: "rapides", reglages: "notifications" }[panneau];
            if (nom)
                Panneaux.basculer(nom);
        }
    }

    // qs ipc call panneaux basculer demarrer (tests, et `ui` pour ouvrir un panneau)
    IpcHandler {
        target: "panneaux"
        function basculer(nom: string): void {
            Panneaux.basculer(nom);
        }
        function parametres(): void {
            Panneaux.parametres = true;
        }
    }

    Variants {
        model: Quickshell.screens
        Fond {}
    }
    Variants {
        model: Quickshell.screens
        BarreDesTaches {}
    }

    MenuDemarrer {}
    MenuContextuel {}
    FenetreParametres {}
    ParametresRapides {}
    Toasts {}
    CentreNotifications {}
}
