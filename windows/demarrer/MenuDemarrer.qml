import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.barre

// Menu Démarrer de Windows 11 : recherche, épinglés, recommandés, toutes les applis, compte et alimentation.
Scope {
    id: menu

    readonly property bool ouvert: Panneaux.ouvert === "demarrer"
    property real progression: 0           // 0 fermé → 1 ouvert
    property string page: "epingles"       // epingles | toutes
    property string recherche: ""
    property string nomUtilisateur: Quickshell.env("USER")

    readonly property var applis: {
        const liste = [...DesktopEntries.applications.values].filter(e => !e.noDisplay);
        liste.sort((a, b) => Noms.nom(a).localeCompare(Noms.nom(b), "fr", { sensitivity: "base" }));
        return liste;
    }
    readonly property var epingles: {
        const ids = (Reglages.valeur("demarrer") || "org.kde.dolphin,brave-origin,fr.bastien.BastiTerm,systemsettings,org.kde.discover,org.kde.kate,org.kde.okular,org.kde.gwenview,org.kde.spectacle,org.kde.kcalc,org.kde.elisa,org.kde.dragonplayer").split(",");
        const choisis = ids.map(id => DesktopEntries.byId(id)).filter(e => e);
        // complète jusqu'à 18 tuiles avec les autres applis, comme la grille d'un Windows neuf
        for (const e of applis) {
            if (choisis.length >= 18)
                break;
            if (!choisis.includes(e))
                choisis.push(e);
        }
        return choisis;
    }
    readonly property var resultats: {
        const q = recherche.trim().toLowerCase();
        if (!q)
            return [];
        const debut = [], dedans = [];
        for (const e of applis) {
            const n = Noms.nom(e).toLowerCase();
            if (n.startsWith(q)) debut.push(e);
            else if (n.includes(q) || (e.genericName ?? "").toLowerCase().includes(q) || e.keywords.some(k => k.toLowerCase().includes(q))) dedans.push(e);
        }
        return debut.concat(dedans).slice(0, 12);
    }
    // « Toutes les applications » : une lettre, puis ses applis
    readonly property var lignesToutes: {
        const lignes = [];
        let lettre = "";
        for (const e of applis) {
            const l = Noms.nom(e).charAt(0).toUpperCase();
            const titre = /[A-ZÀ-Ý]/.test(l) ? l : "#";
            if (titre !== lettre) {
                lettre = titre;
                lignes.push({ lettre: titre });
            }
            lignes.push({ entree: e });
        }
        return lignes;
    }
    property var recents: []

    onOuvertChanged: {
        if (ouvert) {
            page = "epingles";
            alimentation.visible = false;
            recherche = "";
            champ.text = "";
            fichiersRecents.reload();
            fermeture.stop();
            ouverture.restart();
            champ.forceActiveFocus();
        } else {
            ouverture.stop();
            fermeture.restart();
        }
    }

    NumberAnimation {
        id: ouverture
        target: menu; property: "progression"; to: 1
        duration: Theme.dureeOuverture
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree
    }
    NumberAnimation {
        id: fermeture
        target: menu; property: "progression"; to: 0
        duration: Theme.dureeFermeture
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeSortie
    }

    function lancer(entree) {
        entree?.execute();
        Panneaux.fermer();
    }

    Process {
        running: true
        command: ["getent", "passwd", Quickshell.env("USER")]
        stdout: StdioCollector {
            onStreamFinished: {
                const nom = text.split(":")[4]?.split(",")[0];
                if (nom)
                    menu.nomUtilisateur = nom;
            }
        }
    }

    // fichiers récents (ceux que voient aussi Dolphin et les applis KDE)
    FileView {
        id: fichiersRecents
        path: Quickshell.env("HOME") + "/.local/share/recently-used.xbel"
        onLoaded: {
            const liste = [];
            const motif = /<bookmark [^>]*?href="file:\/\/([^"]+)"[^>]*?modified="([^"]+)"/g;
            let m;
            while ((m = motif.exec(text())) !== null)
                liste.push({ chemin: decodeURIComponent(m[1]), date: new Date(m[2]) });
            liste.sort((a, b) => b.date - a.date);
            menu.recents = liste.slice(0, 6);
        }
    }

    function iconeFichier(chemin) {
        const ext = chemin.split(".").pop().toLowerCase();
        const types = { pdf: "application-pdf", png: "image-x-generic", jpg: "image-x-generic", jpeg: "image-x-generic", webp: "image-x-generic",
            mp4: "video-x-generic", mkv: "video-x-generic", mp3: "audio-x-generic", zip: "application-zip", odt: "x-office-document",
            docx: "x-office-document", ods: "x-office-spreadsheet", xlsx: "x-office-spreadsheet", html: "text-html" };
        return types[ext] ?? "text-x-generic";
    }

    function quand(date) {
        const min = Math.floor((Date.now() - date) / 60000);
        if (min < 1) return "À l'instant";
        if (min < 60) return "Il y a " + min + " min";
        const h = Math.floor(min / 60);
        if (h < 24) return "Il y a " + h + " heure" + (h > 1 ? "s" : "");
        return Qt.formatDate(date, "d MMMM");
    }

    // capteur de clics plein écran (hors barre des tâches) : un clic dehors ferme le menu
    PanelWindow {
        visible: menu.ouvert
        anchors { top: true; left: true; right: true; bottom: true }
        margins.bottom: Theme.hauteurBarre
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "windows-capteur"
        MouseArea { anchors.fill: parent; onClicked: Panneaux.fermer() }
    }

    PanelWindow {
        id: fenetre

        visible: menu.ouvert || menu.progression > 0.001
        anchors.bottom: true
        margins.bottom: Theme.hauteurBarre + 12
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 642
        implicitHeight: Math.min(726, (screen?.height ?? 1000) - Theme.hauteurBarre - 24)
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "windows-demarrer"
        WlrLayershell.keyboardFocus: menu.ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        BackgroundEffect.blurRegion: Region { item: cadre; radius: Theme.rayon }

        Rectangle {
            id: cadre
            width: parent.width
            height: parent.height
            y: (1 - menu.progression) * 80
            opacity: Math.min(1, menu.progression * 1.6)
            radius: Theme.rayon
            color: Theme.acrylique
            border.color: Theme.bordure
            clip: true

            Keys.onEscapePressed: Panneaux.fermer()

            // recherche
            Rectangle {
                id: barreRecherche
                x: 32; y: 30
                width: parent.width - 64
                height: 36
                radius: 18
                color: Theme.champ
                border.color: champ.activeFocus ? Theme.bordureForte : Theme.bordure

                Glyphe { x: 16; anchors.verticalCenter: parent.verticalCenter; code: ""; repli: "search"; taille: 14; couleur: Theme.texteSecondaire }
                TextInput {
                    id: champ
                    x: 44
                    width: parent.width - 60
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 14
                    selectionColor: Theme.accent
                    clip: true
                    onTextChanged: menu.recherche = text
                    Keys.onEscapePressed: Panneaux.fermer()
                    Keys.onReturnPressed: if (menu.resultats.length) menu.lancer(menu.resultats[0])
                    Text {
                        visible: !champ.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Rechercher des applications, des paramètres et des documents"
                        color: Theme.texteTertiaire
                        font: champ.font
                    }
                }
            }

            Item {
                id: corps
                x: 0
                y: barreRecherche.y + barreRecherche.height + 20
                width: parent.width
                height: parent.height - y - pied.height

                // page 1 : épinglés et recommandés
                Item {
                    anchors.fill: parent
                    visible: menu.recherche === "" && opacity > 0
                    opacity: menu.page === "epingles" ? 1 : 0
                    x: menu.page === "epingles" ? 0 : -40
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                    EnTete {
                        id: titreEpingles
                        y: 4
                        titre: "Épinglé"
                        bouton: "Toutes les applications"
                        onClic: menu.page = "toutes"
                    }
                    Grid {
                        id: grille
                        x: 26
                        anchors.top: titreEpingles.bottom
                        anchors.topMargin: 10
                        columns: 6
                        Repeater {
                            model: menu.epingles
                            TuileAppli {
                                required property var modelData
                                entree: modelData
                                onLancee: Panneaux.fermer()
                            }
                        }
                    }

                    EnTete {
                        id: titreRecommandes
                        anchors.top: grille.bottom
                        anchors.topMargin: 18
                        titre: "Recommandé"
                        bouton: "Plus"
                    }
                    Grid {
                        x: 26
                        anchors.top: titreRecommandes.bottom
                        anchors.topMargin: 8
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 4
                        Repeater {
                            model: menu.recents
                            Rectangle {
                                required property var modelData
                                width: 290; height: 52
                                radius: Theme.rayonPetit
                                color: zoneRecent.containsMouse ? Theme.survol : "transparent"
                                Image {
                                    x: 10; anchors.verticalCenter: parent.verticalCenter
                                    width: 32; height: 32; sourceSize: Qt.size(64, 64)
                                    source: Quickshell.iconPath(menu.iconeFichier(modelData.chemin), true)
                                }
                                Column {
                                    x: 54; anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 62
                                    Text { width: parent.width; elide: Text.ElideMiddle; text: modelData.chemin.split("/").pop(); color: Theme.texte; font.family: Theme.police; font.pixelSize: 12 }
                                    Text { text: menu.quand(modelData.date); color: Theme.texteSecondaire; font.family: Theme.police; font.pixelSize: 12 }
                                }
                                MouseArea {
                                    id: zoneRecent
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: { Quickshell.execDetached(["xdg-open", modelData.chemin]); Panneaux.fermer(); }
                                }
                            }
                        }
                    }
                }

                // page 2 : toutes les applis, par lettre
                Item {
                    anchors.fill: parent
                    visible: menu.recherche === "" && opacity > 0
                    opacity: menu.page === "toutes" ? 1 : 0
                    x: menu.page === "toutes" ? 0 : 40
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                    EnTete {
                        id: titreToutes
                        y: 4
                        titre: "Toutes les applications"
                        bouton: "Retour"
                        retour: true
                        onClic: menu.page = "epingles"
                    }
                    ListView {
                        anchors.top: titreToutes.bottom
                        anchors.topMargin: 8
                        anchors.bottom: parent.bottom
                        x: 26
                        width: parent.width - 52
                        clip: true
                        model: menu.lignesToutes
                        delegate: Loader {
                            required property var modelData
                            sourceComponent: modelData.lettre ? lettre : appli
                            Component {
                                id: lettre
                                Text {
                                    leftPadding: 12; topPadding: 10; bottomPadding: 4
                                    text: modelData.lettre
                                    color: Theme.texte
                                    font.family: Theme.police
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                }
                            }
                            Component {
                                id: appli
                                LigneAppli {
                                    entree: modelData.entree
                                    onLancee: Panneaux.fermer()
                                }
                            }
                        }
                    }
                }

                // résultats de recherche
                Column {
                    anchors.fill: parent
                    anchors.leftMargin: 26
                    anchors.rightMargin: 26
                    visible: menu.recherche !== ""
                    spacing: 2
                    Text {
                        leftPadding: 12; bottomPadding: 6
                        text: menu.resultats.length ? "Meilleur résultat" : "Aucun résultat pour « " + menu.recherche + " »"
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Repeater {
                        model: menu.resultats
                        LigneAppli {
                            required property var modelData
                            required property int index
                            entree: modelData
                            enAvant: index === 0
                            onLancee: Panneaux.fermer()
                        }
                    }
                }
            }

            // pied : compte et alimentation
            Rectangle {
                id: pied
                anchors.bottom: parent.bottom
                width: parent.width
                height: 64
                color: "#33000000"
                Rectangle { width: parent.width; height: 1; color: Theme.bordure }

                Rectangle {
                    x: 40
                    anchors.verticalCenter: parent.verticalCenter
                    width: compte.implicitWidth + 20; height: 40
                    radius: Theme.rayonPetit
                    color: zoneCompte.containsMouse ? Theme.survol : "transparent"
                    Row {
                        id: compte
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                        Rectangle {
                            width: 32; height: 32; radius: 16
                            color: "#3a3a3a"
                            clip: true
                            Glyphe { anchors.centerIn: parent; code: ""; repli: "user"; taille: 16 }
                            Image {
                                anchors.fill: parent
                                source: "file:///var/lib/AccountsService/icons/" + Quickshell.env("USER")
                                fillMode: Image.PreserveAspectCrop
                                visible: status === Image.Ready
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: menu.nomUtilisateur
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 12
                        }
                    }
                    MouseArea { id: zoneCompte; anchors.fill: parent; hoverEnabled: true }
                }

                BoutonBarre {
                    anchors.right: parent.right
                    anchors.rightMargin: 40
                    largeur: 40
                    enfonce: alimentation.visible
                    onClic: alimentation.visible = !alimentation.visible
                    Glyphe { anchors.centerIn: parent; code: ""; repli: "system-shutdown"; taille: 16 }
                }
            }

            MenuAlimentation {
                id: alimentation
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.bottom: pied.top
                anchors.bottomMargin: -6
                visible: false
                onChoisi: Panneaux.fermer()
            }
        }
    }
}
