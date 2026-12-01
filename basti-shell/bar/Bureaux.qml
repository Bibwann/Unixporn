import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Pastilles des bureaux virtuels : un indicateur unique glisse de l'une à l'autre, les pastilles
// apparaissent et disparaissent en largeur + fondu, un « + » se déplie au survol.
Item {
    id: racine

    property var menu
    property ShellScreen ecran

    readonly property int pas: 22
    readonly property string style: Parametres.valeur("bureaux.style")
    readonly property bool numeros: Parametres.valeur("bureaux.numeros") || style === "chiffres"
    readonly property int indexActif: Math.max(0, Kwin.bureaux.findIndex(b => b.id === Kwin.bureau))
    // comptage calculé une seule fois par tick KWin (évite un .filter() par pastille)
    readonly property var comptesFenetres: {
        const c = {};
        const liste = Kwin.fenetres;
        const tousBureaux = Kwin.bureaux;
        for (let i = 0; i < liste.length; i++) {
            const bs = liste[i].bureaux;
            if (!bs || bs.length === 0) {
                for (let j = 0; j < tousBureaux.length; j++)
                    c[tousBureaux[j].id] = (c[tousBureaux[j].id] || 0) + 1;
            } else {
                for (let j = 0; j < bs.length; j++)
                    c[bs[j]] = (c[bs[j]] || 0) + 1;
            }
        }
        return c;
    }

    // modèle stable (réconcilié par identifiant) : une pastille retirée reste le temps de se replier
    ListModel { id: modele }
    property bool demarre: false

    function synchroniser() {
        const liste = Kwin.bureaux;
        const ids = liste.map(b => b.id);
        for (let i = 0; i < modele.count; i++) {
            if (!ids.includes(modele.get(i).ident) && modele.get(i).vivant)
                modele.setProperty(i, "vivant", false);
        }
        let position = 0;
        liste.forEach(b => {
            let j = -1;
            for (let k = 0; k < modele.count; k++) {
                if (modele.get(k).ident === b.id) {
                    j = k;
                    break;
                }
            }
            if (j < 0) {
                modele.insert(Math.min(position, modele.count), { "ident": b.id, "nom": b.nom, "vivant": true, "neuf": demarre });
            } else {
                modele.setProperty(j, "nom", b.nom);
                modele.setProperty(j, "vivant", true);
                position = j + 1;
            }
            if (j < 0)
                position++;
        });
    }

    function retirer(ident) {
        for (let i = 0; i < modele.count; i++) {
            if (modele.get(i).ident === ident && !modele.get(i).vivant) {
                modele.remove(i);
                return;
            }
        }
    }

    Component.onCompleted: {
        synchroniser();
        demarre = true;
    }
    Connections {
        target: Kwin
        function onBureauxChanged() { racine.synchroniser(); }
    }

    // survol de toute la zone : le « + » garde sa place fixe (zéro décalage de la barre des tâches)
    HoverHandler { id: survol }

    implicitWidth: rangee.width + 22 + 2 * Theme.espaceMoyen
    implicitHeight: Theme.hauteurBarre

    function decaler(sens) {
        const liste = Kwin.bureaux;
        if (liste.length < 2 || limite.running)
            return;
        limite.restart();
        const suivant = (indexActif + sens + liste.length) % liste.length;
        Kwin.allerAuBureau(liste[suivant].id);
    }

    Timer { id: limite; interval: 140 }

    // un seul indicateur : son bord avant part vite, son bord arrière suit (il s'étire pendant le trajet).
    // Position calculée depuis l'index du bureau actif : rien à recopier depuis les pastilles, rien qui puisse rester figé.
    property real precedent: 0
    property bool versDroite: true
    readonly property real cibleGauche: rangee.x + indexActif * pas
    property real bordGauche: cibleGauche
    property real bordDroit: cibleGauche + pas
    onCibleGaucheChanged: {
        versDroite = cibleGauche >= precedent;
        precedent = cibleGauche;
        bordGauche = cibleGauche;
        bordDroit = cibleGauche + pas;
    }

    readonly property int dureeAvant: Theme.niveauAnim >= 3 ? Theme.dureeRapide : Theme.dureeNormale
    readonly property int dureeArriere: Theme.niveauAnim >= 3 ? Theme.dureeNormale * 1.4 : Theme.dureeNormale

    Behavior on bordGauche {
        NumberAnimation {
            duration: racine.versDroite ? racine.dureeArriere : racine.dureeAvant
            easing.type: Theme.courbeDouce
        }
    }
    Behavior on bordDroit {
        NumberAnimation {
            duration: racine.versDroite ? racine.dureeAvant : racine.dureeArriere
            easing.type: Theme.courbeDouce
        }
    }

    // champ de renommage en place
    property string renommeId: ""
    property string renommeInitial: ""
    property real renommeX: 0
    property real renommeY: 0

    function renommer(ident, item) {
        const fenetre = QsWindow.window;
        const p = item.mapToItem(null, 0, item.height);
        renommeX = p.x + (fenetre ? fenetre.margins.left : 0);
        // en barre basse : distance entre le bas de l'écran et le haut de la pastille
        renommeY = Theme.barreEnBas
            ? (fenetre ? fenetre.height - item.mapToItem(null, 0, 0).y + fenetre.margins.bottom : item.height) + 4
            : p.y + (fenetre ? fenetre.margins.top : 0) + 4;
        const b = Kwin.bureaux.find(x => x.id === ident);
        renommeInitial = b ? b.nom : "";
        renommeId = ident;
    }

    function validerNom(texte) {
        if (renommeId === "")
            return;
        const nom = (texte ?? "").trim();
        if (nom !== "")
            Kwin.renommerBureau(renommeId, nom);
        renommeId = "";
    }

    Row {
        id: rangee
        x: Theme.espaceMoyen
        height: parent.height

        Repeater {
            model: modele

            Item {
                id: pastille
                required property int index
                required property string ident
                required property string nom
                required property bool vivant
                required property bool neuf

                property bool entre: !neuf
                property real vivantPresence: (vivant && entre) ? 1 : 0
                readonly property bool actif: ident === Kwin.bureau
                readonly property int nbFenetres: racine.comptesFenetres[ident] ?? 0
                readonly property bool menuOuvert: racine.menu !== undefined && racine.menu !== null && racine.menu.ouvert && racine.menu.cible === pastille

                width: racine.pas * Math.max(0, vivantPresence)
                implicitWidth: width
                height: parent.height

                Component.onCompleted: entre = true

                Behavior on vivantPresence {
                    NumberAnimation {
                        duration: Theme.dureeNormale
                        easing.type: pastille.vivant ? Theme.courbe : Theme.courbeDouce
                        easing.overshoot: Theme.rebond
                    }
                }
                onVivantPresenceChanged: {
                    if (!vivant && vivantPresence < 0.002)
                        Qt.callLater(() => racine.retirer(pastille.ident));
                }

                Text {
                    anchors.centerIn: parent
                    visible: racine.style === "chiffres"
                    textFormat: Text.PlainText
                    text: pastille.index + 1
                    opacity: Math.min(1, Math.max(0, pastille.vivantPresence))
                    color: (zone.containsMouse || pastille.menuOuvert) ? Theme.texte : Theme.texteSecondaire
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(11)
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }

                Rectangle {
                    visible: racine.style !== "chiffres"
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 4
                    opacity: Math.min(1, Math.max(0, pastille.vivantPresence))
                    scale: Math.max(0, pastille.vivantPresence)
                    color: (zone.containsMouse || pastille.menuOuvert) ? Theme.outline : Theme.outlineVariant

                    Behavior on color {
                        ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                    }
                }

                MouseArea {
                    id: zone
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: pastille.vivant
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) {
                            Kwin.allerAuBureau(pastille.ident);
                            return;
                        }
                        if (!racine.menu)
                            return;
                        racine.menu.cible = pastille;
                        racine.menu.ouvrir(pastille, [
                            { "icone": "edit", "texte": "Renommer", "action": () => racine.renommer(pastille.ident, pastille) },
                            { "icone": "add", "texte": "Nouveau bureau", "action": () => Kwin.creerBureau("") },
                            { "sep": true },
                            { "icone": "delete", "texte": "Supprimer", "danger": true, "desactive": Kwin.bureaux.length < 2, "action": () => Kwin.supprimerBureau(pastille.ident) }
                        ], 0, pastille.height + 4);
                    }
                }

                Bulle {
                    cible: pastille
                    visible: zone.containsMouse && !pastille.menuOuvert && racine.renommeId === ""
                    texte: pastille.nom + " · " + pastille.nbFenetres + (pastille.nbFenetres > 1 ? " fenêtres" : " fenêtre")
                }
            }
        }
    }

    // indicateur actif (avec le numéro du bureau si bureaux.numeros)
    Rectangle {
        id: indicateur
        x: racine.style === "points" ? (racine.bordGauche + racine.bordDroit) / 2 - width / 2 : racine.bordGauche + 1
        width: racine.style === "points" ? 8 : Math.max(racine.numeros ? 16 : 8, racine.bordDroit - racine.bordGauche - 2)
        height: racine.numeros ? 16 : 8
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.primary
        visible: Kwin.bureaux.length > 0

        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
        Behavior on height {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }

        Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: racine.indexActif + 1
            color: Theme.surPrimary
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(11)
            font.weight: Font.Medium
            renderType: Text.NativeRendering
            opacity: racine.numeros ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
        }
    }

    // « + » : discret au repos, s'affiche au survol sans décaler les tâches
    Item {
        id: plus
        x: rangee.x + rangee.width
        width: 22
        height: parent.height

        Rectangle {
            anchors.centerIn: parent
            width: 18
            height: 18
            radius: zonePlus.containsMouse ? 6 : 9
            color: zonePlus.containsMouse ? Theme.surfaceContainerHighest : "transparent"
            opacity: survol.hovered ? 1 : 0.25
            scale: zonePlus.pressed ? 0.85 : (survol.hovered ? 1 : 0.8)

            Behavior on opacity {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
            Behavior on color {
                ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
            Behavior on radius {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
            Behavior on scale {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }

            Text {
                anchors.centerIn: parent
                text: "add"
                color: Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(16)
                renderType: Text.NativeRendering
            }
        }

        MouseArea {
            id: zonePlus
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Kwin.creerBureau("")
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (event.angleDelta.y === 0)
                return;
            racine.decaler(event.angleDelta.y < 0 ? 1 : -1);
        }
    }

    // capteur + champ de renommage créé à la demande (multi-écran fiable)
    LazyLoader {
        active: racine.renommeId !== ""

        PanelWindow {
            screen: racine.ecran
            visible: true
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "basti-renommer"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: racine.validerNom(saisie.text)
            }

            Rectangle {
                x: Math.max(8, Math.min(parent.width - width - 8, racine.renommeX - 8))
                y: Theme.barreEnBas ? parent.height - racine.renommeY - height : racine.renommeY
                width: 200
                height: 38
                radius: Theme.rayonMoyen
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Theme.primary

                TextInput {
                    id: saisie
                    anchors.fill: parent
                    anchors.leftMargin: Theme.espaceMoyen
                    anchors.rightMargin: Theme.espaceMoyen
                    verticalAlignment: TextInput.AlignVCenter
                    text: racine.renommeInitial
                    color: Theme.texte
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.surPrimary
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(13)
                    renderType: Text.NativeRendering
                    clip: true
                    selectByMouse: true
                    maximumLength: 40
                    Component.onCompleted: {
                        forceActiveFocus();
                        selectAll();
                    }
                    onAccepted: racine.validerNom(text)
                    Keys.onEscapePressed: racine.renommeId = ""
                }
            }
        }
    }
}
