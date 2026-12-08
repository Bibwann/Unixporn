import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

// Barre des tâches de Windows 11 : 48 px en bas, icônes centrées, zone d'état et horloge à droite.
PanelWindow {
    id: barre

    required property ShellScreen modelData
    screen: modelData

    anchors { left: true; right: true; bottom: true }
    implicitHeight: Theme.hauteurBarre

    // masquage automatique : la barre descend hors de l'écran sauf 2 px, remonte au survol ou quand un panneau est ouvert
    readonly property bool masquerAuto: Reglages.barre("masquerAuto") === "oui"
    readonly property bool cachee: masquerAuto && !survol.hovered && Panneaux.ouvert === ""
    exclusionMode: masquerAuto ? ExclusionMode.Ignore : ExclusionMode.Auto
    property real descente: cachee ? Theme.hauteurBarre - 2 : 0
    Behavior on descente { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    margins.bottom: -descente
    HoverHandler { id: survol }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "windows-barre"

    BackgroundEffect.blurRegion: Region { item: fond }

    // applis épinglées puis fenêtres ouvertes, regroupées par appli comme sous Windows
    readonly property var taches: {
        void DesktopEntries.applications.values;   // réévalué quand la liste des applis change
        const groupes = [];
        const index = {};
        for (const id of Reglages.epingles) {
            const e = DesktopEntries.byId(id);
            if (!e)
                continue;
            index[e.id] = groupes.length;
            groupes.push({ id: e.id, entree: e, fenetres: [] });
        }
        for (const f of Kwin.fenetres) {
            const e = (f.appli ? DesktopEntries.byId(f.appli) : null) ?? DesktopEntries.heuristicLookup(f.classe);
            const id = e ? e.id : (f.appli || f.classe);
            if (index[id] === undefined) {
                index[id] = groupes.length;
                groupes.push({ id: id, entree: e, fenetres: [] });
            }
            groupes[index[id]].fenetres.push(f);
        }
        return groupes;
    }

    // qs ipc call barre winx : menu Win+X (tests)
    IpcHandler {
        target: "barre"
        function winx(): void {
            barre.menuWinX(demarrer.mapToItem(null, 0, 0).x);
        }
    }
    Connections {
        target: Panneaux
        function onMenuWinX() {
            if (barre.screen === Quickshell.screens[0])
                barre.menuWinX(demarrer.mapToItem(null, 0, 0).x);
        }
    }

    function lancer(commande) {
        Applis.executer(commande);
    }

    // menu de Win+X (clic droit sur Démarrer), avec les outils KDE qui tiennent le même rôle
    function menuWinX(x) {
        const alim = [
            { glyphe: "\uE72E", texte: "Verrouiller", action: () => Quickshell.execDetached(["loginctl", "lock-session"]) },
            { glyphe: "\uF3B1", texte: "Se déconnecter", action: () => Quickshell.execDetached(["qdbus6", "org.kde.Shutdown", "/Shutdown", "logout"]) },
            { glyphe: "\uE708", texte: "Mettre en veille", action: () => Quickshell.execDetached(["systemctl", "suspend"]) },
            { glyphe: "\uE7E8", texte: "Arrêter", action: () => Quickshell.execDetached(["systemctl", "poweroff"]) },
            { glyphe: "\uE777", texte: "Redémarrer", action: () => Quickshell.execDetached(["systemctl", "reboot"]) }
        ];
        MenuContexte.ouvrir([
            { texte: "Applications installées", action: () => lancer(["plasma-discover", "--mode", "installed"]) },
            { texte: "Options d’alimentation", action: () => lancer(["systemsettings", "kcm_powerdevilprofilesconfig"]) },
            { texte: "Observateur d’événements", action: () => lancer(["kjournaldbrowser"]) },
            { texte: "Système", action: () => lancer(["systemsettings", "kcm_about-distro"]) },
            { texte: "Gestionnaire de périphériques", action: () => lancer(["kinfocenter"]) },
            { texte: "Connexions réseau", action: () => lancer(["systemsettings", "kcm_networkmanagement"]) },
            { texte: "Gestion des disques", action: () => lancer(["partitionmanager"]) },
            { texte: "Gestion de l’ordinateur", action: () => lancer(["kinfocenter"]) },
            { texte: "Terminal", action: () => lancer(["basti-term"]) },
            { separateur: true },
            { texte: "Gestionnaire des tâches", action: () => lancer(["plasma-systemmonitor"]) },
            { texte: "Paramètres", action: () => lancer(["systemsettings"]) },
            { texte: "Explorateur de fichiers", action: () => lancer(["dolphin"]) },
            { texte: "Rechercher", action: () => Panneaux.basculer("demarrer") },
            { texte: "Exécuter", action: () => lancer(["krunner"]) },
            { separateur: true },
            { texte: "Arrêter ou se déconnecter", sousMenu: true, action: () => MenuContexte.ouvrir(alim, x, true) },
            { texte: "Bureau", action: () => Kwin.montrerBureau() }
        ], x, true);
    }

    Rectangle {
        id: fond
        anchors.fill: parent
        color: Theme.barre

        // clic droit sur une partie vide de la barre
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: e => MenuContexte.ouvrir([
                { glyphe: "\uE713", texte: "Paramètres de la barre des tâches", action: () => Panneaux.parametres = true }
            ], e.x)
        }

        Rectangle { width: parent.width; height: 1; color: Theme.bordure }
    }

    // centre : Démarrer, Rechercher, Vue des tâches, applis
    Row {
        id: centre
        x: Reglages.barre("alignement") === "gauche" ? 12 : (parent.width - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree } }

        BoutonBarre {
            id: demarrer
            enfonce: Panneaux.ouvert === "demarrer"
            onClic: Panneaux.basculer("demarrer")
            onClicDroit: barre.menuWinX(demarrer.mapToItem(null, 0, 0).x)
            LogoWindows { anchors.centerIn: parent; taille: 24; scale: demarrer.appuye ? 0.82 : 1; Behavior on scale { NumberAnimation { duration: 120 } } }
        }

        // Rechercher : zone (défaut de Windows 11 24H2), icône et étiquette, icône seule, ou rien
        readonly property string modeRecherche: Reglages.barre("recherche")
        BoutonBarre {
            visible: centre.modeRecherche === "icone" || centre.modeRecherche === "etiquette"
            largeur: centre.modeRecherche === "etiquette" ? etiquetteRecherche.implicitWidth + 24 : 44
            onClic: Panneaux.basculer("demarrer")
            Row {
                id: etiquetteRecherche
                anchors.centerIn: parent
                spacing: 8
                Glyphe { code: "\uE721"; repli: "search"; taille: 18; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    visible: centre.modeRecherche === "etiquette"
                    text: "Rechercher"
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 14
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
        Rectangle {
            id: recherche
            visible: centre.modeRecherche === "zone"
            width: 196
            height: 36
            anchors.verticalCenter: parent.verticalCenter
            radius: 18
            color: zoneRecherche.containsMouse ? "#24ffffff" : "#1affffff"
            border.color: Theme.bordure

            Row {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Glyphe { code: ""; repli: "search"; taille: 15; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: "Rechercher"
                    color: Theme.texteSecondaire
                    font.family: Theme.police
                    font.pixelSize: 14
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { id: zoneRecherche; anchors.fill: parent; hoverEnabled: true; onClicked: Panneaux.basculer("demarrer") }
        }

        BoutonBarre {
            // Vue des tâches = vue d'ensemble de KWin
            visible: Reglages.barre("vueTaches") === "oui"
            onClic: Quickshell.execDetached(["busctl", "--user", "call", "org.kde.kglobalaccel", "/component/kwin",
                "org.kde.kglobalaccel.Component", "invokeShortcut", "s", "Overview"])
            Glyphe { anchors.centerIn: parent; code: ""; repli: "view-grid"; taille: 22 }
        }

        Repeater {
            model: barre.taches
            BoutonTache {
                required property var modelData
                tache: modelData
            }
        }
    }

    // droite : flèche des icônes cachées, état réseau / son / batterie, horloge, notifications, Afficher le bureau
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        BoutonBarre {
            id: fleche
            visible: icones.elements.length > 0      // sans icône cachée, Windows n'affiche pas la flèche
            largeur: 26
            enfonce: Panneaux.ouvert === "icones"
            onClic: {
                icones.centreX = fleche.mapToItem(null, fleche.width / 2, 0).x;
                Panneaux.basculer("icones");
            }
            Glyphe { anchors.centerIn: parent; code: ""; repli: "go-up"; taille: 12 }
        }

        ZoneEtat {}

        BoutonBarre {
            id: horloge
            visible: Reglages.barre("masquerHorloge") !== "oui"
            largeur: heure.implicitWidth + 24
            enfonce: Panneaux.ouvert === "notifications"
            onClic: Panneaux.basculer("notifications")

            SystemClock { id: temps; precision: SystemClock.Minutes }
            Column {
                id: heure
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    anchors.right: parent.right
                    text: Qt.formatTime(temps.date, "HH:mm")
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 12
                }
                Text {
                    anchors.right: parent.right
                    text: Qt.formatDate(temps.date, "dd/MM/yyyy")
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 12
                }
            }
        }

        BoutonBarre {
            largeur: 32
            enfonce: Panneaux.ouvert === "notifications"
            onClic: Panneaux.basculer("notifications")
            Glyphe {
                anchors.centerIn: parent
                code: Notifs.nePasDeranger ? "" : ""
                repli: Notifs.nePasDeranger ? "notifications-disabled" : "notifications"
                taille: 15
            }
        }
    }

    IconesCachees { id: icones }

    // « Afficher le bureau » : la fine bande tout à droite
    MouseArea {
        visible: Reglages.barre("coinBureau") === "oui"
        anchors.right: parent.right
        width: 8
        height: parent.height
        hoverEnabled: true
        onClicked: Kwin.montrerBureau()
        Rectangle {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 1; height: 16
            color: Theme.bordureForte
            visible: parent.containsMouse
        }
    }
}
