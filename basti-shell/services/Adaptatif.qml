pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Adaptation du shell à la fenêtre active : contact avec la barre, couleur de l'appli, lecteur MPRIS lui appartenant.
Singleton {
    id: racine

    readonly property var fenetre: Kwin.fenetreActive
    readonly property bool barreFlottante: Parametres.valeur("barre.forme") === "flottante"

    // vrai si une fenêtre visible du bureau courant touche la barre de cet écran, ou est agrandie/plein écran
    // aucun état reçu du pont (pas de bureau connu) : on ne sait rien, la barre reste pleine
    readonly property bool etatRecu: Kwin.bureaux.length > 0

    function contactSur(ecran) {
        if (!etatRecu)
            return true;
        // « montrer le bureau » écarte les fenêtres sans les réduire
        if (Kwin.bureauAffiche)
            return false;
        // kwin_script.js envoie y (haut) et bas (distance au bas), relatifs à l'écran
        const seuil = Theme.hauteurBarre + (barreFlottante ? Theme.espaceMoyen * 2 : 0) + 4;
        return Kwin.fenetres.some(f => !f.reduite
            && (f.bureaux.length === 0 || f.bureaux.includes(Kwin.bureau))
            && (!ecran || f.ecran === "" || f.ecran === ecran.name)
            && (f.pleinEcran || (Theme.barreEnBas ? f.bas : f.y) <= seuil));
    }

    function nettoyer(s) {
        return (s ?? "").toString().toLowerCase().replace(/\.desktop$/, "");
    }

    // vrai si le lecteur MPRIS (identité ou entrée .desktop) est celui de l'appli de la fenêtre
    function lecteurDe(lecteur, f) {
        if (!lecteur || !f)
            return false;
        const d = nettoyer(lecteur.desktopEntry);
        const i = nettoyer(lecteur.identity);
        return [nettoyer(f.appli), nettoyer(f.classe)].some(c => c !== ""
            && ((d !== "" && (d === c || c.includes(d) || d.includes(c)))
                || (i !== "" && (i === c || c.includes(i) || i.includes(c)))));
    }

    // cache des entrées .desktop par (appli|classe) : évite heuristicLookup à chaque tick KWin
    property var _cacheEntrees: ({})

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() { racine._cacheEntrees = {}; }
    }

    function entree(f) {
        if (!f)
            return null;
        // la liste des applis arrive après le démarrage : la lire fait réévaluer les icônes quand elle change
        if (DesktopEntries.applications.values.length === 0)
            return null;
        const cle = (f.appli ?? "") + "|" + (f.classe ?? "");
        if (cle in _cacheEntrees)
            return _cacheEntrees[cle];
        const res = (f.appli ? DesktopEntries.heuristicLookup(f.appli) : null)
            ?? DesktopEntries.heuristicLookup((f.classe ?? "").toLowerCase());
        if (res)
            _cacheEntrees[cle] = res;
        return res;
    }

    function appliEpinglee(id) {
        if (DesktopEntries.applications.values.length === 0)
            return null;
        return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
    }

    function memeAppli(f, e) {
        return nettoyer(entree(f)?.id) === nettoyer(e.id);
    }

    function nomAppli(f) {
        return entree(f)?.name || f?.classe || "";
    }

    function iconeAppli(f) {
        if (!f)
            return "";
        const nom = entree(f)?.icon || (f.classe ?? "").toLowerCase();
        return icone(nom, "application-x-executable");
    }

    // Une icône demandée pendant le démarrage ou la réécriture du thème peut rester vide ou en engrenage,
    // son adresse ne changeant pas. Vider puis rendre les adresses force à la redemander.
    property bool iconesPretes: true

    function icone(nom, repli) {
        return iconesPretes ? Quickshell.iconPath(nom, repli) : "";
    }

    // appelé après chaque génération du thème d'icônes (Etat.qml)
    function redemanderIcones() {
        redemander.restart();
    }

    Timer {
        id: redemander
        interval: 3000
        running: true       // une première fois après le démarrage
        onTriggered: {
            racine.iconesPretes = false;
            Qt.callLater(() => racine.iconesPretes = true);
        }
    }


    readonly property string iconeActive: iconeAppli(fenetre)

    function choisir(couleurs) {
        let meilleure = null;
        let score = 0;
        for (const c of couleurs) {
            const l = c.hslLightness;
            const s = c.hslSaturation;
            if (s < 0.25 || l < 0.12 || l > 0.95)
                continue;
            const v = s * (1 - Math.abs(l - 0.55));
            if (v > score) {
                score = v;
                meilleure = c;
            }
        }
        if (!meilleure)
            return "transparent";
        return Qt.hsla(meilleure.hslHue, Math.min(meilleure.hslSaturation, 0.85), Math.max(meilleure.hslLightness, 0.68), 1);
    }

    LazyLoader {
        id: chargeurQuantificateur
        active: Parametres.valeur("couleurs.suivreAppliActive")

        ColorQuantizer {
            source: racine.iconeActive && !String(racine.iconeActive).includes("application-x-executable") ? racine.iconeActive : ""
            depth: 3
            rescaleSize: 48
            onColorsChanged: racine.majAccent()
        }
    }

    function majAccent() {
        const q = chargeurQuantificateur.item;
        if (!Parametres.valeur("couleurs.suivreAppliActive") || !fenetre || !q || q.colors.length === 0)
            Theme.accentAppli = "transparent";
        else
            Theme.accentAppli = choisir(q.colors);
    }

    Connections {
        target: Parametres
        function onLuesChanged() { racine.majAccent(); }
    }
    onFenetreChanged: majAccent()
}
