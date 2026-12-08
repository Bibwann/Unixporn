import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

// Aperçu de basti-shell tiré de ses vrais réglages et fichiers (lus, jamais écrits) : fond vidéo, barre,
// applis épinglées, palette, zone de notification, icônes du bureau à leur place, bulles, languettes.
// Démo : Meta ouvre le lanceur, « term » + Entrée lance basti-term, clic sur l'heure = tableau de bord,
// languette Bureau = fenêtres réduites.
Item {
    id: bureau

    property bool anime: false
    property string fond: ""
    property var reglages: ({})

    property var r: ({})              // ~/.config/basti-shell/reglages.json
    property var p: ({})              // palette matugen
    property var icones: []           // éléments du bureau (lister-bureau.py)
    property var positions: ({})
    property var bulles: ({})
    property string video: ""
    readonly property string home: Quickshell.env("HOME")
    readonly property string dossierShell: home + "/.config/quickshell/basti-shell"
    readonly property string workshop: home + "/.local/share/Steam/steamapps/workshop/content/431960/"
    readonly property string idVideo: (r.fond?.secteur ?? "").startsWith("video:") ? r.fond.secteur.slice(6) : ""

    // l'aperçu fait 1600 px de large ; l'écran réel, en pixels logiques, est plus large
    readonly property real largeurEcran: Quickshell.screens[0]?.width ?? 1600
    readonly property real k: 1600 / largeurEcran
    readonly property real hBarre: (r.barre?.hauteur ?? 40) * k
    readonly property bool enBas: r.barre?.position === "bas"
    readonly property var epingles: r.barre?.epingles ?? []
    readonly property string police: r.police?.texte ?? "Rubik"
    readonly property int tailleIcone: r.fond?.tailleIcones ?? 44

    readonly property color primaire: p.primary ?? "#87d6bd"
    readonly property color surPrimaire: p.on_primary ?? "#00382c"
    readonly property color conteneurPrimaire: p.primary_container ?? "#005140"
    readonly property color surConteneurPrimaire: p.on_primary_container ?? "#a2f2d8"
    readonly property color surface: p.surface ?? "#0f1512"
    readonly property color conteneur: p.surface_container ?? "#1b211e"
    readonly property color conteneurHaut: p.surface_container_high ?? "#252b29"
    readonly property color texte: p.on_surface ?? "#dee4e0"
    readonly property color texteVariante: p.on_surface_variant ?? "#bfc9c3"
    readonly property color tertiaire: p.tertiary ?? "#a8cbe2"
    readonly property string symboles: "Material Symbols Rounded"

    // état de la démo
    property real lanceur: 0
    property real tableau: 0
    property real fenetre: 0
    property string tape: ""
    property bool survolCoin: false

    FileView {
        path: bureau.home + "/.config/basti-shell/reglages.json"
        onLoaded: { try { bureau.r = JSON.parse(text()); } catch (e) {} }
    }
    FileView {
        path: bureau.home + "/.local/state/basti-shell/couleurs.json"
        onLoaded: { try { bureau.p = JSON.parse(text()); } catch (e) {} }
    }
    FileView {
        path: bureau.home + "/.local/state/basti-shell/bureau-positions.json"
        onLoaded: {
            try {
                const d = JSON.parse(text());
                bureau.positions = d[Quickshell.screens[0]?.name ?? ""] ?? Object.values(d)[0] ?? {};
            } catch (e) {}
        }
    }
    FileView {
        path: bureau.home + "/.local/state/basti-shell/bulles.json"
        onLoaded: { try { bureau.bulles = JSON.parse(text()).bulles ?? {}; } catch (e) {} }
    }
    FileView {   // nom du fichier vidéo dans le projet Wallpaper Engine
        path: bureau.idVideo ? bureau.workshop + bureau.idVideo + "/project.json" : ""
        onLoaded: {
            try { bureau.video = bureau.workshop + bureau.idVideo + "/" + JSON.parse(text()).file; } catch (e) {}
        }
    }
    Process {   // même liste que le bureau de basti-shell (script en lecture seule)
        running: true
        command: ["python3", "-I", bureau.dossierShell + "/bridge/lister-bureau.py", bureau.r.fond?.triBureau ?? "type", bureau.home + "/Desktop"]
        stdout: StdioCollector {
            onStreamFinished: { try { bureau.icones = JSON.parse(text); } catch (e) {} }
        }
    }

    readonly property var sortie: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [bureau.sortie] }
    readonly property bool muet: sortie?.audio?.muted ?? false
    readonly property var batterie: UPower.displayDevice

    // applis du lanceur : vraie liste, filtrée par le texte tapé
    readonly property var applis: {
        const q = tape.toLowerCase();
        const score = e => {
            const n = e.name.toLowerCase();
            if (!q || n.startsWith(q)) return 0;
            if (n.includes(q)) return 1;
            if ((e.genericName ?? "").toLowerCase().includes(q)) return 2;
            if (e.keywords.some(m => m.toLowerCase().includes(q))) return 3;
            if ((e.comment ?? "").toLowerCase().includes(q)) return 4;
            return -1;
        };
        return [...DesktopEntries.applications.values].filter(e => !e.noDisplay)
            .map(e => ({ e: e, s: score(e) })).filter(r => r.s >= 0)
            .sort((a, b) => a.s - b.s || a.e.name.toLowerCase().localeCompare(b.e.name.toLowerCase()))
            .map(r => r.e).slice(0, 7);
    }

    // --- fond ---
    Image {
        anchors.fill: parent
        source: bureau.r.fond?.actuel ? "file://" + bureau.r.fond.actuel : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1600
        asynchronous: true
    }
    VideoOutput {
        id: sortieVideo
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        visible: lecteur.playbackState === MediaPlayer.PlayingState
    }
    MediaPlayer {
        id: lecteur
        source: bureau.video ? "file://" + bureau.video : ""
        videoOutput: sortieVideo
        loops: MediaPlayer.Infinite
    }
    onAnimeChanged: anime ? lecteur.play() : lecteur.pause()
    onVideoChanged: if (anime) lecteur.play()

    // --- icônes du bureau, dans la grille de basti-shell (cases de tailleIcone + 52 × tailleIcone + 54) ---
    Item {
        id: grille
        x: 8 * bureau.k
        y: (bureau.enBas ? 8 : 8 + (bureau.r.barre?.hauteur ?? 40)) * bureau.k
        width: parent.width - 16 * bureau.k
        height: parent.height - bureau.hBarre - 16 * bureau.k
        readonly property int colonnes: Math.max(1, Math.floor(width / ((bureau.tailleIcone + 52) * bureau.k)))
        readonly property int lignes: Math.max(1, Math.floor(height / ((bureau.tailleIcone + 54) * bureau.k)))
        readonly property real pasL: width / colonnes
        readonly property real pasH: height / lignes

        Repeater {
            model: bureau.icones
            Item {
                required property var modelData
                readonly property var place: bureau.positions[modelData.fichier]
                visible: place !== undefined
                x: (place?.[0] ?? 0) * grille.pasL
                y: (place?.[1] ?? 0) * grille.pasH
                width: grille.pasL
                height: grille.pasH
                readonly property bool dossierDuShell: modelData.estDossier && modelData.icone === "folder"

                Text {
                    visible: parent.dossierDuShell
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 8 * bureau.k
                    text: "folder"
                    color: bureau.primaire
                    font.family: bureau.symboles
                    font.pixelSize: bureau.tailleIcone * bureau.k
                }
                Image {
                    visible: !parent.dossierDuShell
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 8 * bureau.k
                    width: bureau.tailleIcone * bureau.k; height: width
                    sourceSize: Qt.size(88, 88)
                    fillMode: Image.PreserveAspectFit
                    source: parent.modelData.icone.startsWith("/") ? "file://" + parent.modelData.icone
                        : Quickshell.iconPath(parent.modelData.icone, "application-x-executable")
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: (bureau.tailleIcone + 13) * bureau.k
                    width: parent.width - 8 * bureau.k
                    text: parent.modelData.nom
                    color: "white"
                    style: Text.Raised
                    styleColor: "#cc000000"
                    font.family: bureau.police
                    font.pixelSize: 12 * bureau.k
                    font.weight: Font.Medium
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    // --- bulles posées (bulles.json) : pastille ronde de l'appli ---
    Repeater {
        model: Object.keys(bureau.bulles)
        Rectangle {
            required property string modelData
            readonly property var b: bureau.bulles[modelData]
            x: (b?.x ?? 0) * bureau.k; y: (b?.y ?? 0) * bureau.k
            width: (b?.taille ?? 64) * bureau.k; height: width; radius: width / 2
            color: bureau.conteneurHaut
            border.color: bureau.primaire
            Image { anchors.centerIn: parent; width: parent.width * 0.55; height: width; source: Quickshell.iconPath(parent.modelData, true) }
        }
    }

    // --- fenêtre basti-term ---
    FausseFenetre {
        id: terminal
        x: 420; y: 150; width: 820; height: 520
        titre: "basti-term"
        terminal: true
        boutons: bureau.r.fenetres?.styleBoutons === "pastilles" ? "gauche" : "droite"
        rayon: 12
        apparition: bureau.fenetre
        transformOrigin: Item.Bottom
    }

    // --- barre ---
    Rectangle {
        id: barre
        width: parent.width
        height: bureau.hBarre
        y: bureau.enBas ? parent.height - height : 0
        color: bureau.surface
        z: 10

        Row {
            x: 12 * bureau.k
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14 * bureau.k

            Rectangle {   // bouton du lanceur, rempli quand il est ouvert
                width: 34 * bureau.k; height: width; radius: 10 * bureau.k
                anchors.verticalCenter: parent.verticalCenter
                color: bureau.lanceur > 0.5 ? bureau.primaire : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: "deployed_code"
                    font.family: bureau.symboles
                    font.pixelSize: 22 * bureau.k
                    color: bureau.lanceur > 0.5 ? bureau.surPrimaire : bureau.primaire
                }
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8 * bureau.k
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: (index === 0 ? 30 : 9) * bureau.k; height: 9 * bureau.k; radius: height / 2
                        color: index === 0 ? bureau.primaire : Qt.alpha(bureau.texte, 0.3)
                    }
                }
                Text { text: "add"; font.family: bureau.symboles; font.pixelSize: 15 * bureau.k; color: Qt.alpha(bureau.texte, 0.4); anchors.verticalCenter: parent.verticalCenter }
            }
            Repeater {
                model: bureau.epingles
                Item {
                    required property string modelData
                    width: 30 * bureau.k; height: bureau.hBarre
                    readonly property var entree: DesktopEntries.byId(modelData)
                    Image {
                        anchors.centerIn: parent
                        width: 24 * bureau.k; height: width
                        sourceSize: Qt.size(48, 48)
                        source: Quickshell.iconPath(parent.entree?.icon ?? modelData, true)
                    }
                    Rectangle {
                        visible: /term/i.test(modelData) && bureau.fenetre > 0.5
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2 * bureau.k
                        width: 16 * bureau.k; height: 3 * bureau.k; radius: height / 2
                        color: bureau.primaire
                    }
                }
            }
        }

        Rectangle {   // heure, en pilule pleine quand le tableau est ouvert
            id: heure
            anchors.centerIn: parent
            width: texteHeure.implicitWidth + 24 * bureau.k
            height: 28 * bureau.k
            radius: height / 2
            color: bureau.tableau > 0.5 ? bureau.conteneurPrimaire : "transparent"
            Text {
                id: texteHeure
                anchors.centerIn: parent
                text: Qt.formatTime(new Date(), "HH:mm")
                color: bureau.tableau > 0.5 ? bureau.surConteneurPrimaire : bureau.texte
                font.family: bureau.police
                font.pixelSize: 15 * bureau.k
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 8 * bureau.k
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14 * bureau.k

            Repeater {
                model: SystemTray.items
                Image {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18 * bureau.k; height: width
                    sourceSize: Qt.size(36, 36)
                    source: modelData.icon
                }
            }
            Text { text: "lock"; font.family: bureau.symboles; font.pixelSize: 19 * bureau.k; color: bureau.texte; anchors.verticalCenter: parent.verticalCenter }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: pilule.implicitWidth + 22 * bureau.k
                height: 28 * bureau.k
                radius: height / 2
                color: bureau.conteneur
                Row {
                    id: pilule
                    anchors.centerIn: parent
                    spacing: 9 * bureau.k
                    Rectangle { width: 6 * bureau.k; height: width; radius: width / 2; color: bureau.primaire; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "wifi"; font.family: bureau.symboles; font.pixelSize: 17 * bureau.k; color: bureau.texte; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: bureau.muet ? "volume_off" : "volume_up"; font.family: bureau.symboles; font.pixelSize: 17 * bureau.k; color: bureau.texte; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        visible: bureau.batterie?.isLaptopBattery ?? false
                        text: Math.round((bureau.batterie?.percentage ?? 0) * 100) + "%"
                        color: bureau.texte
                        font.family: bureau.police
                        font.pixelSize: 12 * bureau.k
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
    }

    // --- lanceur : naît de la barre, à gauche ---
    Rectangle {
        id: panneauLanceur
        x: 0
        y: bureau.enBas ? barre.y - height : bureau.hBarre
        z: 9
        width: 478 * bureau.k
        height: (piedLanceur.y + piedLanceur.height + 12 * bureau.k) * bureau.lanceur
        visible: bureau.lanceur > 0.01
        color: bureau.surface
        bottomRightRadius: 22 * bureau.k
        clip: true

        Column {
            id: colonneLanceur
            x: 12 * bureau.k; y: 10 * bureau.k
            width: parent.width - 24 * bureau.k
            spacing: 10 * bureau.k
            opacity: Math.min(1, bureau.lanceur * 1.4)

            Rectangle {   // recherche
                width: parent.width; height: 44 * bureau.k
                radius: 14 * bureau.k
                color: bureau.conteneur
                border.width: 2 * bureau.k
                border.color: bureau.primaire
                Text { x: 12 * bureau.k; anchors.verticalCenter: parent.verticalCenter; text: "search"; font.family: bureau.symboles; font.pixelSize: 19 * bureau.k; color: bureau.texteVariante }
                Text {
                    x: 44 * bureau.k; anchors.verticalCenter: parent.verticalCenter
                    text: bureau.tape || "Rechercher applis, = calcul, > commande…"
                    color: bureau.tape ? bureau.texte : bureau.texteVariante
                    font.family: bureau.police; font.pixelSize: 14 * bureau.k
                    renderType: Text.NativeRendering
                }
                Rectangle {   // curseur de saisie
                    x: 44 * bureau.k + (bureau.tape ? mesure.implicitWidth + 1 : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1.5; height: 18 * bureau.k
                    color: bureau.texte
                    Text { id: mesure; visible: false; text: bureau.tape; font.family: bureau.police; font.pixelSize: 14 * bureau.k }
                    SequentialAnimation on opacity { loops: Animation.Infinite; running: bureau.lanceur > 0.5
                        NumberAnimation { to: 0; duration: 500 } NumberAnimation { to: 1; duration: 500 } }
                }
            }
            Row {   // catégories
                spacing: 6 * bureau.k
                Repeater {
                    model: ["Toutes", "Internet", "Dev", "Système", "Outils"]
                    Rectangle {
                        required property string modelData
                        required property int index
                        width: puce.implicitWidth + 18 * bureau.k; height: 26 * bureau.k; radius: height / 2
                        color: index === 0 ? bureau.conteneurPrimaire : bureau.conteneurHaut
                        Text { id: puce; anchors.centerIn: parent; text: parent.modelData; color: index === 0 ? bureau.surConteneurPrimaire : bureau.texteVariante; font.family: bureau.police; font.pixelSize: 12 * bureau.k; font.weight: Font.Medium; renderType: Text.NativeRendering }
                    }
                }
            }
            Repeater {   // applis
                model: bureau.applis
                Rectangle {
                    required property var modelData
                    required property int index
                    width: parent.width; height: 52 * bureau.k
                    radius: 12 * bureau.k
                    color: index === 0 ? bureau.conteneurPrimaire : "transparent"
                    Image { x: 10 * bureau.k; anchors.verticalCenter: parent.verticalCenter; width: 30 * bureau.k; height: width; sourceSize: Qt.size(60, 60); source: Quickshell.iconPath(parent.modelData.icon, "application-x-executable") }
                    Column {
                        x: 54 * bureau.k; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 64 * bureau.k
                        Text { text: modelData.name; color: index === 0 ? bureau.surConteneurPrimaire : bureau.texte; font.family: bureau.police; font.pixelSize: 14 * bureau.k; font.weight: Font.DemiBold; renderType: Text.NativeRendering }
                        Text { width: parent.width; elide: Text.ElideRight; text: modelData.comment || modelData.genericName; color: index === 0 ? bureau.surConteneurPrimaire : bureau.texteVariante; font.family: bureau.police; font.pixelSize: 11.5 * bureau.k; renderType: Text.NativeRendering }
                    }
                }
            }
        }
    }

    // pied du lanceur : nombre d'applis et raccourcis (positionné hors de la colonne pour garder sa place)
    Row {
        id: piedLanceur
        parent: panneauLanceur
        x: 12 * bureau.k
        y: colonneLanceur.y + 44 * bureau.k + 26 * bureau.k + 7 * 62 * bureau.k + 20 * bureau.k
        spacing: 8 * bureau.k
        opacity: Math.min(1, bureau.lanceur * 1.4)
        Text { anchors.verticalCenter: parent.verticalCenter; text: [...DesktopEntries.applications.values].filter(e => !e.noDisplay).length + " applis"; color: bureau.texteVariante; font.family: bureau.police; font.pixelSize: 11 * bureau.k; rightPadding: 12 * bureau.k; renderType: Text.NativeRendering }
        Repeater {
            model: [["folder", "Fichiers"], ["terminal", "Terminal"], ["settings", "Paramètres"], ["palette", "Thème"]]
            Rectangle {
                required property var modelData
                width: rangee.implicitWidth + 16 * bureau.k; height: 28 * bureau.k; radius: 8 * bureau.k
                color: bureau.conteneurHaut
                Row {
                    id: rangee
                    anchors.centerIn: parent
                    spacing: 5 * bureau.k
                    Text { text: modelData[0]; font.family: bureau.symboles; font.pixelSize: 14 * bureau.k; color: bureau.texte; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: modelData[1]; font.family: bureau.police; font.pixelSize: 11.5 * bureau.k; color: bureau.texte; renderType: Text.NativeRendering; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
    }

    // --- tableau de bord : sous l'heure ---
    Rectangle {
        id: panneauTableau
        anchors.horizontalCenter: parent.horizontalCenter
        y: bureau.hBarre
        z: 9
        width: 420 * bureau.k
        height: 392 * bureau.k * bureau.tableau
        visible: bureau.tableau > 0.01
        color: bureau.surface
        bottomLeftRadius: 22 * bureau.k
        bottomRightRadius: 22 * bureau.k
        clip: true

        Column {
            x: 14 * bureau.k; y: 10 * bureau.k
            width: parent.width - 28 * bureau.k
            spacing: 10 * bureau.k
            opacity: Math.min(1, bureau.tableau * 1.4)

            Rectangle {
                width: parent.width; height: 196 * bureau.k; radius: 16 * bureau.k
                color: bureau.conteneur
                Column {
                    anchors.centerIn: parent
                    spacing: 6 * bureau.k
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        Text { text: Qt.formatTime(new Date(), "HH"); color: bureau.texte; font.family: bureau.police; font.pixelSize: 72 * bureau.k; font.weight: Font.Medium; renderType: Text.NativeRendering }
                        Text { text: ":" + Qt.formatTime(new Date(), "mm"); color: bureau.primaire; font.family: bureau.police; font.pixelSize: 72 * bureau.k; font.weight: Font.Medium; renderType: Text.NativeRendering }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: { const t = Qt.locale("fr_FR").toString(new Date(), "dddd d MMMM"); return t.charAt(0).toUpperCase() + t.slice(1); }
                        color: bureau.texte; font.family: bureau.police; font.pixelSize: 16 * bureau.k; font.weight: Font.DemiBold; renderType: Text.NativeRendering
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 180 * bureau.k; height: 4 * bureau.k; radius: height / 2
                        color: bureau.conteneurHaut
                        Rectangle { width: parent.width * (new Date().getHours() * 60 + new Date().getMinutes()) / 1440; height: parent.height; radius: height / 2; color: bureau.primaire }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Semaine " + bureau.semaine(new Date()) + " · " + new Date().getFullYear()
                        color: bureau.texteVariante; font.family: bureau.police; font.pixelSize: 12 * bureau.k; renderType: Text.NativeRendering
                    }
                }
            }
            Rectangle {
                width: parent.width; height: 160 * bureau.k; radius: 16 * bureau.k
                color: bureau.conteneur
                Row {
                    anchors.centerIn: parent
                    spacing: 22 * bureau.k
                    Repeater {
                        model: [["memory", "CPU", jauges.cpu, bureau.primaire], ["memory_alt", "RAM", jauges.ram, bureau.texteVariante], ["thermometer", "Temp.", jauges.temp, bureau.tertiaire]]
                        Column {
                            required property var modelData
                            spacing: 6 * bureau.k
                            Item {
                                width: 96 * bureau.k; height: width
                                Canvas {
                                    anchors.fill: parent
                                    property real v: modelData[2]
                                    property color c: modelData[3]
                                    onVChanged: requestPaint()
                                    onPaint: {
                                        const g = getContext("2d"); g.reset();
                                        g.lineWidth = 7 * bureau.k; g.lineCap = "round";
                                        g.strokeStyle = Qt.alpha(bureau.texte, 0.12);
                                        g.beginPath(); g.arc(width / 2, height / 2, width / 2 - 5 * bureau.k, 0, 2 * Math.PI); g.stroke();
                                        g.strokeStyle = c;
                                        g.beginPath(); g.arc(width / 2, height / 2, width / 2 - 5 * bureau.k, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(1, v)); g.stroke();
                                    }
                                }
                                Column {
                                    anchors.centerIn: parent
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; font.family: bureau.symboles; font.pixelSize: 15 * bureau.k; color: bureau.texte }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1] === "Temp." ? Math.round(modelData[2] * 100) + "°C" : Math.round(modelData[2] * 100) + "%"; color: bureau.texte; font.family: bureau.police; font.pixelSize: 14 * bureau.k; font.weight: Font.DemiBold; renderType: Text.NativeRendering }
                                }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; color: bureau.texteVariante; font.family: bureau.police; font.pixelSize: 12 * bureau.k; renderType: Text.NativeRendering }
                        }
                    }
                }
            }
        }
    }

    // numéro de semaine ISO, comme CarteHorloge
    function semaine(d) {
        const jeudi = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7));
        return 1 + Math.floor((jeudi - Date.UTC(jeudi.getUTCFullYear(), 0, 1)) / 604800000);
    }

    // mesures réelles du tableau : charge, mémoire, température
    QtObject {
        id: jauges
        property real cpu: 0
        property real ram: 0
        property real temp: 0
    }
    FileView {
        id: charge
        path: "/proc/loadavg"
        onLoaded: jauges.cpu = Math.min(1, parseFloat(text().split(" ")[0]) / 8)
    }
    FileView {
        id: memoire
        path: "/proc/meminfo"
        onLoaded: {
            const t = text();
            const total = parseInt(t.match(/MemTotal:\s+(\d+)/)?.[1] ?? "1");
            const dispo = parseInt(t.match(/MemAvailable:\s+(\d+)/)?.[1] ?? "0");
            jauges.ram = 1 - dispo / total;
        }
    }
    Process {   // même capteur que Mesures.qml : x86_pkg_temp, sinon Tctl, k10temp, coretemp, acpitz
        running: true
        command: ["sh", "-c", "for t in x86_pkg_temp Tctl k10temp coretemp acpitz; do for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat \"$z/type\" 2>/dev/null)\" = \"$t\" ] && { cat \"$z/temp\"; exit 0; }; done; done"]
        stdout: StdioCollector { onStreamFinished: jauges.temp = parseInt(text) / 100000 }
    }

    // --- languettes des coins : Aperçu à gauche, Bureau à droite ---
    Repeater {
        model: [["gauche", "grid_view", "Aperçu"], ["droite", "desktop_windows", "Bureau"]]
        Rectangle {
            required property var modelData
            readonly property bool grand: modelData[0] === "droite" && bureau.survolCoin
            z: 11
            width: (grand ? 78 : 34) * bureau.k
            height: (grand ? 22 : 8) * bureau.k
            x: modelData[0] === "droite" ? bureau.width - width : 0
            y: bureau.enBas ? barre.y - height : bureau.height - height
            color: bureau.surface
            topLeftRadius: modelData[0] === "droite" ? 7 * bureau.k : 0
            topRightRadius: modelData[0] === "droite" ? 0 : 7 * bureau.k
            Behavior on width { NumberAnimation { duration: 95; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 95; easing.type: Easing.OutCubic } }
            Row {
                anchors.centerIn: parent
                spacing: 4 * bureau.k
                visible: parent.grand
                Text { text: modelData[1]; font.family: bureau.symboles; font.pixelSize: 13 * bureau.k; color: bureau.primaire; anchors.verticalCenter: parent.verticalCenter }
                Text { text: modelData[2]; font.family: bureau.police; font.pixelSize: 11 * bureau.k; color: bureau.texte; renderType: Text.NativeRendering; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    // --- démo ---
    Curseur {
        id: souris
        visible: bureau.anime
        taille: 22
        x: 900; y: 560
    }
    Touche { id: touche; k: 1 }

    SequentialAnimation {
        running: bureau.anime
        loops: Animation.Infinite
        onStopped: { bureau.lanceur = 0; bureau.tableau = 0; bureau.fenetre = 0; bureau.tape = ""; bureau.survolCoin = false; }

        ScriptAction { script: { charge.reload(); memoire.reload(); } }
        PropertyAction { target: souris; property: "glisse"; value: false }
        PropertyAction { target: souris; property: "x"; value: 900 }
        PropertyAction { target: souris; property: "y"; value: 560 }
        PropertyAction { target: souris; property: "glisse"; value: true }
        PauseAnimation { duration: 700 }

        // Meta : le lanceur descend de la barre
        ScriptAction { script: touche.appuyer("Meta") }
        PauseAnimation { duration: 420 }
        NumberAnimation { target: bureau; property: "lanceur"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        PauseAnimation { duration: 500 }
        PropertyAction { target: bureau; property: "tape"; value: "t" }
        PauseAnimation { duration: 140 }
        PropertyAction { target: bureau; property: "tape"; value: "te" }
        PauseAnimation { duration: 140 }
        PropertyAction { target: bureau; property: "tape"; value: "ter" }
        PauseAnimation { duration: 140 }
        PropertyAction { target: bureau; property: "tape"; value: "term" }
        PauseAnimation { duration: 700 }

        // Entrée : basti-term s'ouvre
        ScriptAction { script: touche.appuyer("Entrée") }
        PauseAnimation { duration: 420 }
        NumberAnimation { target: bureau; property: "lanceur"; to: 0; duration: 220; easing.type: Easing.InCubic }
        PropertyAction { target: bureau; property: "tape"; value: "" }
        NumberAnimation { target: bureau; property: "fenetre"; to: 1; duration: 340; easing.type: Easing.OutBack }
        PauseAnimation { duration: 900 }

        // clic sur l'heure : tableau de bord
        PropertyAction { target: souris; property: "x"; value: 806 }
        PropertyAction { target: souris; property: "y"; value: 12 }
        PauseAnimation { duration: 720 }
        ScriptAction { script: souris.clic() }
        NumberAnimation { target: bureau; property: "tableau"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        PauseAnimation { duration: 2000 }
        PropertyAction { target: souris; property: "x"; value: 1180 }
        PropertyAction { target: souris; property: "y"; value: 760 }
        PauseAnimation { duration: 700 }
        ScriptAction { script: souris.clic() }
        NumberAnimation { target: bureau; property: "tableau"; to: 0; duration: 260; easing.type: Easing.InCubic }
        PauseAnimation { duration: 500 }

        // languette Bureau : la fenêtre se réduit
        PropertyAction { target: souris; property: "x"; value: 1570 }
        PropertyAction { target: souris; property: "y"; value: 982 }
        PauseAnimation { duration: 700 }
        PropertyAction { target: bureau; property: "survolCoin"; value: true }
        PauseAnimation { duration: 500 }
        ScriptAction { script: souris.clic() }
        NumberAnimation { target: bureau; property: "fenetre"; to: 0; duration: 260; easing.type: Easing.InCubic }
        PauseAnimation { duration: 600 }
        PropertyAction { target: bureau; property: "survolCoin"; value: false }
        PropertyAction { target: souris; property: "x"; value: 900 }
        PropertyAction { target: souris; property: "y"; value: 560 }
        PauseAnimation { duration: 1200 }
    }
}
