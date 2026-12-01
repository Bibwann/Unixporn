import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Page {
    id: racine

    titre: "À propos"

    property string version: "…"

    Process {
        running: true
        command: ["git", "-C", Quickshell.shellDir, "log", "-1", "--format=%h"]
        stdout: StdioCollector {
            onStreamFinished: racine.version = text.trim() || "inconnue"
        }
    }

    Ligne {
        titre: "basti-shell"
        description: "Shell Quickshell par-dessus KWin."
        Text {
            textFormat: Text.PlainText
            text: racine.version
            color: Theme.primary
            font.family: "monospace"
            font.pixelSize: Theme.tailleTexte
            renderType: Text.NativeRendering
        }
    }
    Ligne {
        titre: "Fichier de réglages"
        description: Parametres.chemin
    }
    Ligne {
        titre: "Raccourcis"
        description: "Voir l'onglet « Bureaux et raccourcis »."
    }
}
