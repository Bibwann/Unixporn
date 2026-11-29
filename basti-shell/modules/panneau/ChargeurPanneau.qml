import QtQuick
import Quickshell
import qs.services

// Charge un panneau à sa première ouverture et le garde 15 s après fermeture (animation de sortie, réouverture immédiate).
// LazyLoader n'accepte qu'un composant : le minuteur et la liaison à Etat vivent donc à côté de lui.
Scope {
    id: racine

    required property string nom
    required property Component panneau
    property bool garder: false

    Connections {
        target: Etat
        function onPanneauChanged() {
            if (Etat.panneau === racine.nom) {
                oubli.stop();
                racine.garder = true;
            } else if (racine.garder) {
                oubli.restart();
            }
        }
    }

    Timer {
        id: oubli
        interval: 15000
        onTriggered: racine.garder = false
    }

    LazyLoader {
        active: Etat.panneau === racine.nom || racine.garder
        component: racine.panneau
    }
}
