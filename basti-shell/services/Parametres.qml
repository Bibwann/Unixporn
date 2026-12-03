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
            "boutonApercu": "bas-gauche", // languette « Aperçu » (vue d'ensemble de KWin) : aucun | bas-gauche | bas-droite
            "forme": "collee",            // collee | flottante
            "opacite": 1.0,
            "transparenteSurBureauVide": true,
            "flou": true,
            "titre": true,
            "etiquettes": "survol",       // survol | toujours | jamais : nom et titre à côté de l'icône de l'appli active
            "taches": true,
            "epingles": [],               // liste d'identifiants .desktop épinglés dans la barre
            "tray": true,
            "indReseau": true,            // indicateur Wi-Fi / Ethernet dans la pilule de droite
            "indConfidentialite": true,   // témoin micro / caméra / partage d'écran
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
            "actuel": "",                 // image fixe : sur batterie, et partout si `secteur` est vide
            "secteur": "",                // sur secteur : "" (même image), chemin d'image ou "video:<id Workshop>"
            "videoSurBatterie": true      // la vidéo joue aussi sur batterie (jamais en profil Économie)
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
        "raccourcis": {
            "copilot": "lanceur"          // aucun | lanceur | tableau | reglages | apercu | capture | pressepapiers
        },
        "lanceur": {
            "fichiers": true              // chercher aussi les fichiers indexés
        },
        "bulles": {
            "style": "galets",            // galets | bulles | gouttes | epure
            "boutons": true,              // petit bouton « bulle » au survol des commandes
            "exclues": []                 // types qu'on ne veut jamais proposer
        },
        "reglagesRapides": {              // éléments facultatifs du panneau Réglages
            "cafeine": true,
            "avion": true,
            "peripheriques": true         // batterie de la souris, du casque…
        },
        "bureaux": {
            "numeros": false,             // numéro du bureau affiché dans la pastille active
            "style": "pastilles"          // pastilles | chiffres | points
        },
        "tableau": {
            "largeur": 420,               // largeur du tableau de bord (px)
            "detailsOuverts": false       // détails système dépliés à l'ouverture
        },
        "notifications": {
            "duree": 6,                   // secondes d'affichage quand l'appli n'impose pas la sienne
            "position": "droite",         // droite | centre (en haut)
            "nePasDeranger": false,       // les bulles se taisent (les critiques passent), l'historique garde tout
            "apercu": true,               // le texte du message dans la bulle (faux : titre seul, le texte reste dans l'historique)
            "son": false                  // petit son à l'arrivée d'une bulle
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
            "lancement": true,            // le logo d'une appli grossit au centre quand on la lance
            "bulles": true,               // micro-bulles semées par les bulles en mouvement
            "bullesSouples": true,        // les bulles se déforment et tremblent comme du savon
            "niveau": "expressif",        // aucune | sobre | expressif | maximum
            "vitesse": 1.0,               // multiplicateur des durées (0.5 = deux fois plus vite)
            "panneaux": "auto",           // auto (selon le niveau) | glisse | deplie | morphing | fondu | zoom
            "notifications": "glisse",    // glisse | fondu | zoom | chute
            "courbe": "auto"              // auto | douce | ressort | rebond | nette
        },
        "disposition": {                  // ordre des éléments (Personnaliser > Avancé)
            "reglages": ["son", "luminosite", "tuiles", "notifications", "batterie", "liens", "alimentation"],
            "tableau": ["horloge", "lecteur", "calendrier", "ressources"],
            "barreGauche": ["lanceur", "bureaux", "taches", "titre"],
            "barreDroite": ["tray", "indicateurs"],
            "masques": []                 // "zone.element" retirés de l'affichage
        },
        "pressepapiers": {
            "expirationHeures": 24        // une copie est effacée après ce délai ; 0 = jamais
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

    // 700 : réglages et états (bulles, positions) ne regardent que leur propriétaire
    Component.onCompleted: Quickshell.execDetached(["sh", "-c", "mkdir -p -m 700 \"$1\" \"$2\"", "_", dossier, Quickshell.env("HOME") + "/.local/state/basti-shell"])
    Component.onDestruction: enregistrer()

    function lire(objet, cle) {
        return cle.split(".").reduce((o, k) => (o === undefined || o === null) ? undefined : o[k], objet);
    }

    // le type du défaut fait foi : un réglage édité à la main avec le mauvais type ("abc" pour une taille) retombe sur le défaut
    function memeType(v, defaut) {
        if (defaut === undefined || defaut === null)
            return true;
        if (Array.isArray(defaut))
            return Array.isArray(v);
        return typeof v === typeof defaut && !Array.isArray(v) && v !== null && !(typeof v === "number" && !isFinite(v));
    }

    function valeur(cle) {
        const v = lire(lues, cle);
        const defaut = lire(defauts, cle);
        return v === undefined || !memeType(v, defaut) ? defaut : v;
    }

    // Ordre choisi, débarrassé des noms inconnus ; les éléments absents (ajoutés depuis) vont à la fin.
    function ordre(zone) {
        const base = defauts.disposition[zone];
        const choisi = valeur("disposition." + zone);
        const garde = Array.isArray(choisi) ? choisi.filter((id, i) => base.includes(id) && choisi.indexOf(id) === i) : [];
        return garde.concat(base.filter(id => !garde.includes(id)));
    }

    function rang(zone, id) {
        return ordre(zone).indexOf(id);
    }

    function montre(zone, id) {
        return !valeur("disposition.masques").includes(zone + "." + id);
    }

    // applis épinglées dans la barre, dans leur ordre
    function epingler(id, oui) {
        const reste = valeur("barre.epingles").filter(e => e !== id);
        ecrire("barre.epingles", oui ? reste.concat(id) : reste);
    }

    function deplacerEpingle(id, pas) {
        const l = valeur("barre.epingles").slice();
        const i = l.indexOf(id), j = i + pas;
        if (i < 0 || j < 0 || j >= l.length)
            return;
        l[i] = l[j];
        l[j] = id;
        ecrire("barre.epingles", l);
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
        // le fond « de base » de ce PC (fond-defaut.json, hors dépôt) survit à la réinitialisation
        let base = {};
        try {
            base = JSON.parse(fondDefaut.text() || "{}");
        } catch (e) {
            console.warn("fond-defaut.json illisible :", e);
        }
        lues = base;
        dernierTexteEcrit = JSON.stringify(base) + "\n";
        fichier.setText(dernierTexteEcrit);
    }

    FileView {
        id: fondDefaut
        path: racine.chemin.replace(/reglages\.json$/, "fond-defaut.json")
        blockLoading: true
        printErrors: false      // absent tant que ce PC n'a pas de fond de base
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
            const brut = text();
            // vide en cours d'exécution : un éditeur ou un script est en train de réécrire le fichier, la copie en mémoire reste juste
            if (racine.charge && (brut.trim() === "" || brut === racine.dernierTexteEcrit))
                return;
            try {
                const chargees = JSON.parse(brut.trim() === "" ? "{}" : brut);
                if (typeof chargees !== "object" || chargees === null || Array.isArray(chargees))
                    throw new Error("la racine n'est pas un objet");
                racine.lues = racine.fusion(chargees, racine.enAttente);
                racine.dernierTexteEcrit = "";
                racine.illisible = false;
                if (!racine.charge)
                    Quickshell.execDetached(["cp", "-f", racine.chemin, racine.chemin + ".bak"]);   // dernière version lisible, au cas où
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
