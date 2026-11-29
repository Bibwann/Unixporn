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
            "hauteur": 40,                // épaisseur de la barre
            "position": "haut",           // haut | bas : bord de l'écran où se pose la barre
            "boutonBureau": "bas-droite", // aucun | bas-gauche | bas-droite : bouton discret pour afficher le bureau
            "forme": "collee",            // collee | flottante
            "opacite": 1.0,
            "transparenteSurBureauVide": true,
            "flou": true,
            "contenuSelonAppli": true,
            "titre": true,
            "etiquettes": "survol",       // survol | toujours | jamais : nom, titre et lecteur à côté de l'icône de l'appli active
            "taches": true,
            "epingles": [],               // liste d'identifiants .desktop épinglés dans la barre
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
        "apparence": {
            "densite": 1.0                // multiplicateur des marges et espacements du shell (0.5 à 1.3)
        },
        "fond": {
            "parLeShell": true,
            "iconesBureau": true,         // grille des fichiers/raccourcis de ~/Desktop
            "tailleIcones": 44,           // icônes du bureau (px)
            "triBureau": "type",          // type (Dossiers → Applis → Fichiers) | nom | date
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
            "vitesse": 1.0,               // multiplicateur des durées (0.5 = deux fois plus vite)
            "panneaux": "auto",           // auto (selon le niveau) | glisse | deplie | morphing | fondu | zoom
            "notifications": "glisse",    // glisse | fondu | zoom | chute
            "courbe": "auto"              // auto | douce | ressort | rebond | nette
        },
        "police": {
            "texte": "Rubik",
            "taille": 13
        }
    })

    property var lues: ({})
    property bool charge: false
    property bool illisible: false      // JSON invalide sur le disque : ne jamais l'écraser
    property var enAttente: ({})        // seules les clés modifiées pas encore enregistrées
    property bool ecritureEnAttente: false
    property string dernierTexteEcrit: ""
    readonly property string dossier: Quickshell.env("HOME") + "/.config/basti-shell"
    readonly property string chemin: dossier + "/reglages.json"

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dossier])
    Component.onDestruction: enregistrer()

    function lire(objet, cle) {
        return cle.split(".").reduce((o, k) => (o === undefined || o === null) ? undefined : o[k], objet);
    }

    function valeur(cle) {
        const v = lire(lues, cle);
        return v === undefined ? lire(defauts, cle) : v;
    }

    // fusion récursive des objets ; les listes et les valeurs simples de `ajout` remplacent celles de `base`
    function fusion(base, ajout) {
        const estObjet = o => typeof o === "object" && o !== null && !Array.isArray(o);
        const res = Object.assign({}, base);
        for (const k in ajout)
            res[k] = estObjet(res[k]) && estObjet(ajout[k]) ? fusion(res[k], ajout[k]) : ajout[k];
        return res;
    }

    function ecrire(cle, v) {
        const meme = JSON.stringify(valeur(cle)) === JSON.stringify(v) && JSON.stringify(lire(lues, cle)) === JSON.stringify(v);
        if (meme)
            return;
        const modif = cle.split(".").reduceRight((valeur, k) => ({ [k]: valeur }), v);
        enAttente = fusion(enAttente, modif);
        lues = fusion(lues, modif);
        ecritureEnAttente = true;
        if (charge)
            ecritureDifferee.restart();
    }

    function enregistrer() {
        ecritureDifferee.stop();
        if (!ecritureEnAttente || !charge || illisible)
            return;
        ecritureEnAttente = false;
        enAttente = {};
        const contenu = JSON.stringify(lues, null, 2) + "\n";
        dernierTexteEcrit = contenu;
        fichier.setText(contenu);
    }

    function reinitialiser() {
        ecritureDifferee.stop();
        ecritureEnAttente = false;
        illisible = false;
        enAttente = {};
        lues = {};
        dernierTexteEcrit = "{}\n";
        fichier.setText("{}\n");
    }

    Timer {
        id: ecritureDifferee
        interval: 150
        onTriggered: racine.enregistrer()
    }

    FileView {
        id: fichier
        path: racine.chemin
        watchChanges: true
        blockWrites: true    // écriture terminée au retour : lue juste après par les scripts, jamais perdue au rechargement
        onFileChanged: reload()
        onLoadFailed: {
            racine.charge = true;
            if (racine.ecritureEnAttente)
                racine.enregistrer();
        }
        onLoaded: {
            const brut = text() || "{}";
            if (racine.charge && brut === racine.dernierTexteEcrit)
                return;
            try {
                const chargees = JSON.parse(brut);
                racine.lues = racine.fusion(chargees, racine.enAttente);
                racine.dernierTexteEcrit = "";
                racine.illisible = false;
                racine.charge = true;
                racine.enregistrer();
            } catch (e) {
                racine.illisible = true;
                racine.charge = true;
                console.warn("reglages.json illisible, aucune écriture tant qu'il n'est pas corrigé :", e);
            }
        }
    }
}
