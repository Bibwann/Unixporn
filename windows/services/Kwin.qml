pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Copie du service Kwin de basti-shell : même pont (exécuté, jamais modifié), lancé depuis le dossier de basti-shell.
Singleton {
    id: racine

    property string bureau: ""
    property bool bureauAffiche: false
    property bool bureauCouvert: false
    property bool apercu: false         // vue d'ensemble de KWin ouverte
    property bool verrouille: false
    property var bureaux: []
    property var fenetres: []

    readonly property var fenetreActive: fenetres.find(f => f.active) ?? null
    readonly property var fenetresDuBureau: fenetres.filter(f => f.bureaux.length === 0 || f.bureaux.includes(bureau))

    signal basculer(string panneau)
    signal osd(string icone, real valeur, string texte)
    signal disqueInsere(var disque)

    function envoyer(commande) {
        if (pont.running)
            pont.write(JSON.stringify(commande) + "\n");
    }

    function activer(id) {
        envoyer({ "cmd": "activer", "id": id });
    }

    function reduire(id) {
        envoyer({ "cmd": "reduire", "id": id });
    }

    function fermer(id) {
        envoyer({ "cmd": "fermer", "id": id });
    }

    function action(nom, id) {   // agrandir | pleinEcran | dessus | tousBureaux
        envoyer({ "cmd": nom, "id": id });
    }

    function versBureau(id, bureauCible) {
        envoyer({ "cmd": "versBureau", "id": id, "bureau": bureauCible });
    }

    function tuer(pid) {
        envoyer({ "cmd": "tuer", "pid": pid });
    }

    function creerBureau(nom) {
        envoyer({ "cmd": "creerBureau", "nom": nom ?? "" });
    }

    function supprimerBureau(id) {
        envoyer({ "cmd": "supprimerBureau", "id": id });
    }

    function renommerBureau(id, nom) {
        envoyer({ "cmd": "renommerBureau", "id": id, "nom": nom });
    }

    // ferme l'appli d'une icône de la zone de notification (SystemTrayItem.id) ; forcer = SIGKILL
    function quitterIcone(id, forcer) {
        envoyer({ "cmd": forcer ? "tuerIcone" : "quitterIcone", "id": id });
    }

    function montrerBureau() {
        envoyer({ "cmd": "montrerBureau" });
    }

    function allerAuBureau(id) {
        envoyer({ "cmd": "bureau", "id": id });
    }

    function traiter(ligne) {
        let evenement;
        try {
            evenement = JSON.parse(ligne);
        } catch (e) {
            return;
        }
        if (typeof evenement !== "object" || evenement === null)
            return;
        if (evenement.type === "etat") {
            if (bureau !== evenement.bureau)
                bureau = evenement.bureau;
            bureauCouvert = !!evenement.bureauCouvert;
            const nb = Array.isArray(evenement.bureaux) ? evenement.bureaux : [];
            let bureauxModifies = nb.length !== bureaux.length;
            if (!bureauxModifies) {
                for (let i = 0; i < nb.length; i++) {
                    if (nb[i].id !== bureaux[i].id || nb[i].nom !== bureaux[i].nom) {
                        bureauxModifies = true;
                        break;
                    }
                }
            }
            if (bureauxModifies)
                bureaux = nb;
            fenetres = Array.isArray(evenement.fenetres) ? evenement.fenetres : [];
        } else if (evenement.type === "basculer") {
            if (typeof evenement.panneau === "string")
                basculer(evenement.panneau);
        } else if (evenement.type === "osd") {
            osd(evenement.icone ?? "info", evenement.valeur ?? -1, evenement.texte ?? "");
        } else if (evenement.type === "bureauAffiche") {
            bureauAffiche = !!evenement.actif;
        } else if (evenement.type === "apercu") {
            apercu = !!evenement.actif;
        } else if (evenement.type === "verrou") {
            verrouille = !!evenement.actif;
        } else if (evenement.type === "disqueInsere") {
            disqueInsere(evenement.disque);
        }
    }

    Process {
        id: pont
        command: [
            "sh", "-c",
            "b=\"$1/bridge/pont-rs/target/release/basti-pont\"; [ -x \"$b\" ] && exec \"$b\" \"$1/bridge/kwin_script.js\" || exec python3 \"$1/bridge/pont.py\"",
            "_", Quickshell.env("BASTI_SHELL_DIR") || Quickshell.env("HOME") + "/.config/quickshell/basti-shell"
        ]
        running: true
        stdinEnabled: true
        stdout: SplitParser {
            onRead: ligne => racine.traiter(ligne)
        }
        onRunningChanged: if (running) racine.debutPont = Date.now()
        onExited: {
            // l'état d'un pont mort serait faux (écran « verrouillé » ou aperçu bloqué, fenêtres disparues)
            racine.fenetres = [];
            racine.bureauCouvert = false;
            racine.bureauAffiche = false;
            racine.apercu = false;
            racine.verrouille = false;
            // un pont qui tombe aussitôt (mise à jour cassée) ne doit pas être relancé en boucle
            racine.delaiRelance = Date.now() - racine.debutPont > 30000 ? 1000 : Math.min(racine.delaiRelance * 2, 30000);
            relance.restart();
        }
    }

    property double debutPont: 0
    property int delaiRelance: 1000

    Timer {
        id: relance
        interval: racine.delaiRelance
        onTriggered: pont.running = true
    }
}
