pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.services

// Adaptation du shell à la fenêtre active : contact avec la barre, couleur de l'appli, lecteur MPRIS correspondant.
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

    // lecteur MPRIS dont l'identité ou l'entrée .desktop correspond à l'appli de la fenêtre active
    readonly property var lecteur: {
        if (!Parametres.valeur("barre.contenuSelonAppli"))
            return null;
        const f = fenetre;
        if (!f)
            return null;
        const cles = [nettoyer(f.appli), nettoyer(f.classe)].filter(c => c !== "");
        return Mpris.players.values.find(p => {
            const d = nettoyer(p.desktopEntry);
            const i = nettoyer(p.identity);
            return cles.some(c => (d !== "" && (d === c || c.includes(d) || d.includes(c)))
                || (i !== "" && (i === c || c.includes(i) || i.includes(c))));
        }) ?? null;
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
        const cle = (f.appli ?? "") + "|" + (f.classe ?? "");
        if (cle in _cacheEntrees)
            return _cacheEntrees[cle];
        const res = (f.appli ? DesktopEntries.heuristicLookup(f.appli) : null)
            ?? DesktopEntries.heuristicLookup((f.classe ?? "").toLowerCase());
        _cacheEntrees[cle] = res;
        return res;
    }

    function nomAppli(f) {
        return entree(f)?.name || f?.classe || "";
    }

    function iconeAppli(f) {
        if (!f)
            return "";
        const nom = entree(f)?.icon || (f.classe ?? "").toLowerCase();
        return Quickshell.iconPath(nom, "application-x-executable");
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
