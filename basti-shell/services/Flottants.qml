pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Les bulles posées sur le bureau : lesquelles, leur place, leur taille et leur comportement.
Singleton {
    id: racine

    property var reglages: ({})     // type -> { x, y, taille, dessus, suit, fige }
    property var bulles: []         // types de bulles posées, réaffecté seulement quand la liste change
    signal fermeture(var types)    // bulles à ranger : la grappe les fait éclater puis les retire

    function relire(suivants) {
        reglages = suivants;
        const posees = Object.keys(suivants);
        if (posees.join() !== bulles.join())
            bulles = posees;
    }

    function enregistrer(suivants) {
        relire(suivants);
        fichier.setText(JSON.stringify({ "bulles": suivants }) + "\n");
    }

    // ——— bulles ———
    // `changements` : type -> réglages à fusionner
    function noterBulles(changements) {
        const suite = Object.assign({}, reglages);
        for (const type in changements)
            suite[type] = Object.assign({}, suite[type], changements[type]);
        enregistrer(suite);
    }

    function noterBulle(type, changements) {
        noterBulles({ [type]: changements });
    }

    // ce qu'on accepte de voir en bulle (Personnaliser > Bulles et widgets)
    function permise(type) {
        return !Parametres.valeur("bulles.exclues").includes(type);
    }

    function permettre(type, oui) {
        const reste = Parametres.valeur("bulles.exclues").filter(t => t !== type);
        Parametres.ecrire("bulles.exclues", oui ? reste : reste.concat(type));
        if (!oui && bulles.indexOf(type) >= 0)
            fermeture([type]);
    }

    function ajouter(types) {
        const nouvelles = {};
        for (const type of [].concat(types)) {
            if (bulles.indexOf(type) >= 0 || !permise(type))
                continue;
            // x < 0 : le bureau choisit une place libre
            nouvelles[type] = { "x": -1, "y": -1, "taille": Catalogue.entree(type).taille, "suit": true, "dessus": true };
        }
        noterBulles(nouvelles);
    }

    function retirer(types) {
        const suite = Object.assign({}, reglages);
        for (const type of [].concat(types))
            delete suite[type];
        enregistrer(suite);
    }

    function basculerBulle(type) {
        if (bulles.indexOf(type) >= 0)
            fermeture([type]);
        else
            ajouter(type);
    }

    FileView {
        id: fichier
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/basti-shell/bulles.json"
        printErrors: false      // absent tant que rien n'est sorti
        onLoaded: {
            try {
                racine.relire(JSON.parse(text()).bulles ?? {});
            } catch (e) {
                console.warn("bulles.json illisible :", e);
            }
        }
    }
}
