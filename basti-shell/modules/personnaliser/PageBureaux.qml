import QtQuick
import Quickshell
import qs.services

Page {
    id: racine

    titre: "Bureaux et raccourcis"

    readonly property int nombre: Kwin.bureaux.length

    Ligne {
        titre: "Nombre de bureaux"
        description: "Crée ou supprime le dernier bureau (les fenêtres sont déplacées, jamais fermées)."
        Row {
            spacing: 12

            Bouton {
                texte: "−"
                enabled: racine.nombre > 1
                opacity: enabled ? 1 : 0.4
                onClique: Kwin.supprimerBureau(Kwin.bureaux[Kwin.bureaux.length - 1].id)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                horizontalAlignment: Text.AlignHCenter
                textFormat: Text.PlainText
                text: racine.nombre
                color: Theme.texte
                font.family: Theme.policeTexte
                font.pixelSize: Theme.tailleTexte + 2
                font.weight: Font.Medium
                renderType: Text.NativeRendering
            }
            Bouton {
                texte: "+"
                enabled: racine.nombre < 20
                opacity: enabled ? 1 : 0.4
                onClique: Kwin.creerBureau("")
            }
        }
    }
    Ligne {
        titre: "Style de l'indicateur"
        description: "Pastilles, chiffres ou points."
        Segments {
            modele: [{ "v": "pastilles", "t": "Pastilles" }, { "v": "chiffres", "t": "Chiffres" }, { "v": "points", "t": "Points" }]
            valeur: Parametres.valeur("bureaux.style")
            onChoisi: v => Parametres.ecrire("bureaux.style", v)
        }
    }
    Ligne {
        titre: "Numéro dans la pastille active"
        description: "Affiche le numéro du bureau courant dans la barre."
        Interrupteur { valeur: Parametres.valeur("bureaux.numeros"); onBascule: v => Parametres.ecrire("bureaux.numeros", v) }
    }
    Ligne {
        titre: "Noms des bureaux"
        description: "Modifie le texte puis Entrée."
        pleine: true
        Column {
            width: parent.width
            spacing: 8

            Repeater {
                model: Kwin.bureaux

                Rectangle {
                    id: champ
                    required property var modelData
                    required property int index
                    width: parent.width
                    height: 38
                    radius: Theme.rayonMoyen
                    color: Theme.surfaceContainerHigh
                    border.width: saisie.activeFocus ? 2 : 1
                    border.color: saisie.activeFocus ? Theme.primary : Theme.outlineVariant

                    Behavior on border.color {
                        ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                    }

                    Text {
                        id: numero
                        x: Theme.espaceMoyen
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: champ.index + 1
                        color: Theme.texteSecondaire
                        font.family: Theme.policeTexte
                        font.pixelSize: Theme.tailleTexte
                        renderType: Text.NativeRendering
                    }
                    TextInput {
                        id: saisie
                        anchors.left: numero.right
                        anchors.leftMargin: Theme.espaceMoyen
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.espaceMoyen
                        anchors.verticalCenter: parent.verticalCenter
                        text: champ.modelData.nom
                        color: Theme.texte
                        selectionColor: Theme.primary
                        selectedTextColor: Theme.surPrimary
                        font.family: Theme.policeTexte
                        font.pixelSize: Theme.tailleTexte
                        renderType: Text.NativeRendering
                        clip: true
                        selectByMouse: true
                        maximumLength: 40
                        onAccepted: {
                            const n = text.trim();
                            if (n !== "" && n !== champ.modelData.nom)
                                Kwin.renommerBureau(champ.modelData.id, n);
                            focus = false;
                        }
                        onActiveFocusChanged: if (!activeFocus) text = champ.modelData.nom
                    }
                }
            }
        }
    }

    Text {
        text: "Raccourcis"
        color: Theme.texte
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte + 3
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }
    Column {
        width: parent.width

        LigneRaccourci { touches: "Meta | Meta+Espace"; action: "Lanceur d'applications" }
        LigneRaccourci { touches: "Meta+A"; action: "Tableau de bord" }
        LigneRaccourci { touches: "Meta+N"; action: "Réglages rapides et notifications" }
        LigneRaccourci { touches: "Meta+,"; action: "Personnaliser" }
        LigneRaccourci { touches: "Meta+V"; action: "Historique du presse-papiers" }
        LigneRaccourci { touches: "Meta+Maj+S"; action: "Capture d'écran" }
        LigneRaccourci { touches: "Meta+Q"; action: "Fermer la fenêtre" }
        LigneRaccourci { touches: "Meta+1…9"; action: "Aller au bureau N" }
        LigneRaccourci { touches: "Meta+Maj+1…9"; action: "Envoyer la fenêtre au bureau N" }
        LigneRaccourci { touches: "Meta+Ctrl+N"; action: "Nouveau bureau" }
        LigneRaccourci { touches: "Meta+Ctrl+W"; action: "Supprimer le bureau courant" }
        LigneRaccourci { touches: "Meta+Ctrl+←"; action: "Bureau précédent" }
        LigneRaccourci { touches: "Meta+Ctrl+→"; action: "Bureau suivant" }
    }
    Bouton {
        texte: "Modifier les raccourcis…"
        onClique: Etat.lancerAppli(["systemsettings", "kcm_keys"])
    }
}
