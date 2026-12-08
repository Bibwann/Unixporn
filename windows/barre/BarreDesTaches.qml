import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Barre des tâches de Windows 11 : 48 px en bas, icônes centrées, zone d'état et horloge à droite.
PanelWindow {
    id: barre

    required property ShellScreen modelData
    screen: modelData

    anchors { left: true; right: true; bottom: true }
    implicitHeight: Theme.hauteurBarre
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

    Rectangle {
        id: fond
        anchors.fill: parent
        color: Theme.barre

        Rectangle { width: parent.width; height: 1; color: Theme.bordure }
    }

    // centre : Démarrer, Rechercher, Vue des tâches, applis
    Row {
        id: centre
        anchors.centerIn: parent
        spacing: 4

        BoutonBarre {
            id: demarrer
            enfonce: Panneaux.ouvert === "demarrer"
            onClic: Panneaux.basculer("demarrer")
            LogoWindows { anchors.centerIn: parent; taille: 24; scale: demarrer.appuye ? 0.82 : 1; Behavior on scale { NumberAnimation { duration: 120 } } }
        }

        // champ de recherche (réglage par défaut de Windows 11 24H2)
        Rectangle {
            id: recherche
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
            largeur: 26
            Glyphe { anchors.centerIn: parent; code: ""; repli: "go-up"; taille: 12 }
        }

        ZoneEtat {}

        BoutonBarre {
            id: horloge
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

    // « Afficher le bureau » : la fine bande tout à droite
    MouseArea {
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
