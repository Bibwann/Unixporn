pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Réglages de basti-shell, lus et écrits dans ~/.config/basti-shell/reglages.json (rechargés à chaud).
// Lecture : Parametres.valeur("barre.hauteur") ; écriture : Parametres.ecrire("barre.hauteur", 44).
Singleton {
    id: racine

    readonly property var defauts: ({
        "couleurs": {
            "source": "fond",            // fond | appli | fixe
            "schema": "scheme-tonal-spot", // types de matugen
            "preference": "auto",          // auto : couleur qui couvre le plus le fond (bridge/analyser-fond.py) | darkness | saturation | lightness | value
            "accentFixe": "#ffb690",
            "contraste": 0,
            "suivreAppliActive": false    // l'accent prend la couleur de l'icône de l'appli active
        },
        "barre": {
            "position": "haut",           // haut | bas | gauche | droite
            "hauteur": 40,                // épaisseur de la barre (largeur si elle est verticale)
            "boutonBureau": "bas-droite", // aucun | bas-gauche | bas-droite : bouton discret pour afficher le bureau
            "forme": "collee",            // collee | flottante
            "opacite": 1.0,
            "transparenteSurBureauVide": true,
            "flou": true,
            "contenuSelonAppli": true,
            "titre": true,
            "etiquettes": "survol",       // survol | toujours | jamais : nom, titre et lecteur à côté de l'icône de l'appli active
            "taches": true,
            "tray": true,
            "indReseau": true,            // indicateur Wi-Fi / Ethernet dans la pilule de droite
            "indSon": true,               // indicateur volume / muet
            "indBatterie": true,          // indicateur batterie
            "indPctBatterie": true,       // pourcentage à côté de l'icône batterie
            "horloge": "centre",          // centre | droite
            "secondes": false,
            "format24h": true,            // false : 12 h avec AM/PM
            "date": "courte",             // courte | longue | aucune : date à côté de l'heure
            "tailleIcones": 22,           // icônes des tâches (celles de la zone de notification : 4 px de moins)
            "espacementIcones": 2,        // espace entre icônes (px)
            "indicateurAppli": "trait",   // trait | point | fond : marque de l'appli active
            "ombre": true                 // ombre de la barre flottante
        },
        "fond": {
            "parLeShell": true,
            "dossier": "",                // vide = ~/Pictures/Wallpapers
            "actuel": ""                  // chemin de l'image active
        },
        "fenetres": {
            "styleBoutons": "pastilles"   // pastilles | contours | mac (Aurorae BastiShell)
        },
        "osd": {
            "actif": true,                // bulle volume / micro / luminosité (touches Fn)
            "duree": 1.6                  // secondes d'affichage
        },
        "energie": {
            "alertes": true,              // notifications batterie basse / critique
            "seuilBas": 20,
            "seuilCritique": 8
        },
        "bureaux": {
            "numeros": false,             // numéro du bureau affiché dans la pastille active
            "style": "pastilles"          // pastilles | chiffres | points
        },
        "tableau": {
            "largeur": 420                // largeur du tableau de bord (px)
        },
        "notifications": {
            "duree": 6,                   // secondes d'affichage quand l'appli n'impose pas la sienne
            "position": "droite"          // droite | centre (en haut)
        },
        "panneaux": {
            "flouFond": true,             // flou du bureau derrière un panneau ou un menu ouvert
            "voile": 0.15                 // opacité du voile noir derrière (0 à 0.5)
        },
        "bordures": {
            "rayon": 14,                  // panneaux et cartes du shell
            "epaisseur": 0,
            "couleur": "outline",         // outline | primary | aucune
            "rayonFenetres": 14,          // coins des fenêtres (KWin)
            "contourFenetres": true,
            "ombreFenetres": 40
        },
        "animations": {
            "niveau": "expressif",        // aucune | sobre | expressif | maximum
            "vitesse": 1.0                // multiplicateur des durées (0.5 = deux fois plus vite)
        },
        "police": {
            "texte": "Rubik",
            "taille": 13
        }
    })

    property var lues: ({})
    readonly property string chemin: Quickshell.env("HOME") + "/.config/basti-shell/reglages.json"

    function lire(objet, cle) {
        return cle.split(".").reduce((o, k) => (o === undefined || o === null) ? undefined : o[k], objet);
    }

    function valeur(cle) {
        const v = lire(lues, cle);
        return v === undefined ? lire(defauts, cle) : v;
    }

    function ecrire(cle, v) {
        const copie = JSON.parse(JSON.stringify(lues));
        const parties = cle.split(".");
        let o = copie;
        for (let i = 0; i < parties.length - 1; i++) {
            if (typeof o[parties[i]] !== "object" || o[parties[i]] === null)
                o[parties[i]] = {};
            o = o[parties[i]];
        }
        o[parties[parties.length - 1]] = v;
        lues = copie;
        fichier.setText(JSON.stringify(copie, null, 2) + "\n");
    }

    function reinitialiser() {
        lues = {};
        fichier.setText("{}\n");
    }

    FileView {
        id: fichier
        path: racine.chemin
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                racine.lues = JSON.parse(text() || "{}");
            } catch (e) {
                console.warn("reglages.json illisible :", e);
            }
        }
    }
}
