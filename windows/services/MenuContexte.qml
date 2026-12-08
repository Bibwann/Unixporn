pragma Singleton

import QtQuick
import Quickshell

// Menu contextuel ouvert (un seul, comme les autres panneaux) : ses lignes et sa position au-dessus de la barre.
// Ligne : { glyphe, icone, texte, action } ; { separateur: true } ; { titre: true, texte, icone }.
Singleton {
    property var elements: []
    property real x: 0            // centre horizontal voulu, en coordonnées d'écran
    property bool aGauche: false  // aligné à gauche de x (menu Win+X) plutôt que centré

    function ouvrir(lignes, centre, gauche) {
        elements = lignes;
        x = centre;
        aGauche = gauche ?? false;
        Panneaux.ouvert = "menu";
    }
}
