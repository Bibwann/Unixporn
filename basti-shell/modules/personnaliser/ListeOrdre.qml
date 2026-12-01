import QtQuick
import qs.services

// Éléments d'une zone : glisser pour déplacer, flèches pour ajuster, œil pour retirer ou remettre.
Column {
    id: racine

    required property string zone
    required property string titre
    required property var noms                  // id -> libellé
    property var reglagesVisibilite: ({})       // id -> clé booléenne existante qui commande sa visibilité
    property var fixes: []                      // déplaçables mais toujours affichés
    readonly property var ordre: Parametres.ordre(zone)
    readonly property int pas: 46

    width: parent ? parent.width : 0
    spacing: 8

    function montre(id) {
        const cle = reglagesVisibilite[id];
        return cle ? Parametres.valeur(cle) : Parametres.montre(zone, id);
    }

    function basculer(id) {
        const cle = reglagesVisibilite[id];
        if (cle) {
            Parametres.ecrire(cle, !Parametres.valeur(cle));
            return;
        }
        const nom = zone + "." + id;
        const masques = Parametres.valeur("disposition.masques");
        Parametres.ecrire("disposition.masques", masques.includes(nom) ? masques.filter(m => m !== nom) : masques.concat(nom));
    }

    function deplacer(de, vers) {
        const cible = Math.max(0, Math.min(ordre.length - 1, vers));
        if (cible === de)
            return;
        const nouveau = ordre.slice();
        nouveau.splice(cible, 0, nouveau.splice(de, 1)[0]);
        Parametres.ecrire("disposition." + zone, nouveau);
    }

    function parDefaut() {
        Parametres.ecrire("disposition." + zone, Parametres.defauts.disposition[zone]);
        Parametres.ecrire("disposition.masques", Parametres.valeur("disposition.masques").filter(m => !m.startsWith(zone + ".")));
        for (const id in reglagesVisibilite)
            Parametres.ecrire(reglagesVisibilite[id], true);
    }

    Item {
        width: parent.width
        height: defaut.height

        Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: racine.titre
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.tailleTexte + 2
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
        Bouton {
            id: defaut
            anchors.right: parent.right
            texte: "Par défaut"
            onClique: racine.parDefaut()
        }
    }

    Item {
        width: parent.width
        height: racine.ordre.length * racine.pas

        Repeater {
            model: racine.ordre

            Rectangle {
                id: ligne

                required property string modelData
                required property int index
                readonly property bool visibleDansShell: racine.montre(modelData)

                width: parent.width
                height: racine.pas - 6
                y: index * racine.pas
                z: prise.drag.active ? 2 : 1
                radius: Theme.rayonPetit
                color: prise.drag.active ? Theme.surfaceContainerHighest : Theme.surfaceContainer

                // le glissement casse la liaison de y : elle est rétablie au relâchement
                function ranger() {
                    y = Qt.binding(() => ligne.index * racine.pas);
                }

                MouseArea {
                    id: prise

                    anchors.fill: parent
                    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    drag.target: ligne
                    drag.axis: Drag.YAxis
                    drag.minimumY: 0
                    drag.maximumY: (racine.ordre.length - 1) * racine.pas
                    preventStealing: true
                    onReleased: {
                        const vers = Math.round(ligne.y / racine.pas);
                        const de = ligne.index;
                        ligne.ranger();
                        racine.deplacer(de, vers);
                    }
                    onCanceled: ligne.ranger()
                }

                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "drag_indicator"
                    color: Theme.texteSecondaire
                    font.family: Theme.policeIcones
                    font.pixelSize: 20
                }

                Text {
                    x: 44
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: racine.noms[ligne.modelData]
                    color: Theme.texte
                    opacity: ligne.visibleDansShell ? 1 : 0.4
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.tailleTexte
                    renderType: Text.NativeRendering
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: [
                            { "icone": "keyboard_arrow_up", "actif": ligne.index > 0, "action": () => racine.deplacer(ligne.index, ligne.index - 1) },
                            { "icone": "keyboard_arrow_down", "actif": ligne.index < racine.ordre.length - 1, "action": () => racine.deplacer(ligne.index, ligne.index + 1) },
                            { "icone": ligne.visibleDansShell ? "visibility" : "visibility_off", "actif": true, "action": () => racine.basculer(ligne.modelData) }
                        ]

                        Rectangle {
                            id: touche

                            required property var modelData

                            visible: !(modelData.icone.startsWith("visibility") && racine.fixes.includes(ligne.modelData))

                            width: 30
                            height: 30
                            radius: 15
                            opacity: modelData.actif ? 1 : 0.3
                            color: survol.containsMouse && modelData.actif ? Theme.surfaceContainerHighest : "transparent"

                            Text {
                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: touche.modelData.icone
                                color: Theme.texte
                                font.family: Theme.policeIcones
                                font.pixelSize: 19
                            }
                            MouseArea {
                                id: survol

                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: touche.modelData.actif
                                cursorShape: Qt.PointingHandCursor
                                onClicked: touche.modelData.action()
                            }
                        }
                    }
                }
            }
        }
    }
}
