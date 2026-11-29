pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: racine

    property string bureau: ""
    property bool bureauAffiche: false
    property var bureaux: []
    property var fenetres: []
    property var disques: []

    readonly property var fenetreActive: fenetres.find(f => f.active) ?? null
    readonly property var fenetresDuBureau: fenetres.filter(f => f.bureaux.length === 0 || f.bureaux.includes(bureau))

    signal basculer(string panneau)
    signal osd(string icone, real valeur, string texte)
    signal disqueInsere(var disque)
    signal disqueErreur(string nom, string message)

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

    function monterDisque(objet) {
        envoyer({ "cmd": "monterDisque", "objet": objet });
    }

    function ejecterDisque(objet, drive, nom) {
        envoyer({ "cmd": "ejecterDisque", "objet": objet, "drive": drive ?? "", "nom": nom ?? "" });
    }

    function traiter(ligne) {
        let evenement;
        try {
            evenement = JSON.parse(ligne);
        } catch (e) {
            return;
        }
        if (evenement.type === "etat") {
            if (bureau !== evenement.bureau)
                bureau = evenement.bureau;
            bureauAffiche = !!evenement.bureauAffiche;
            const nb = evenement.bureaux || [];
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
            fenetres = evenement.fenetres;
        } else if (evenement.type === "basculer") {
            basculer(evenement.panneau);
        } else if (evenement.type === "osd") {
            osd(evenement.icone ?? "info", evenement.valeur ?? -1, evenement.texte ?? "");
        } else if (evenement.type === "disques") {
            disques = evenement.liste ?? [];
        } else if (evenement.type === "disqueInsere") {
            disqueInsere(evenement.disque);
        } else if (evenement.type === "disqueErreur") {
            disqueErreur(evenement.nom ?? "", evenement.message ?? "");
        }
    }

    Process {
        id: pont
        command: [
            "sh", "-c",
            "b=\"$1/bridge/pont-rs/target/release/basti-pont\"; [ -x \"$b\" ] && exec \"$b\" \"$1/bridge/kwin_script.js\" || exec python3 \"$1/bridge/pont.py\"",
            "_", Quickshell.shellDir
        ]
        running: true
        stdinEnabled: true
        stdout: SplitParser {
            onRead: ligne => racine.traiter(ligne)
        }
        onExited: relance.restart()
    }

    Timer {
        id: relance
        interval: 1000
        onTriggered: pont.running = true
    }
}
