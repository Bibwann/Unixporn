import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.services
import qs.modules.bulles
import qs.modules.notifications
import qs.modules.panneau
import qs.modules.personnaliser

PanelWindow {
    id: racine

    readonly property bool ouvert: Etat.panneau === "reglages"
    property real progression: 0
    property string sousMenu: ""        // "" | "son" | "wifi" | "bluetooth" | "batterie"
    property var reseauMdp: null        // WifiNetwork en attente de mot de passe
    property var reseauEnCours: null
    property string erreurWifi: ""
    property bool afficherMdp: false
    property string confirmerOubliWifi: ""

    Timer {
        id: resetConfirmerOubli
        interval: 3000
        onTriggered: {
            racine.confirmerOubliWifi = "";
        }
    }

    Timer {
        id: effacerErreurWifi
        interval: 6000
        onTriggered: racine.erreurWifi = ""
    }

    Connections {
        target: racine.reseauEnCours
        function onConnectionFailed(reason) {
            const detail = reason !== undefined ? (" (" + ConnectionFailReason.toString(reason) + ")") : "";
            racine.erreurWifi = "Échec de connexion à " + (racine.reseauEnCours?.name ?? "ce réseau") + detail;
            effacerErreurWifi.restart();
        }
    }

    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property var micro: Pipewire.defaultAudioSource
    readonly property var batterie: UPower.displayDevice
    readonly property bool aBatterie: batterie !== null && batterie.ready && batterie.isPresent

    Binding {
        target: Batterie
        property: "actif"
        value: racine.ouvert && racine.aBatterie
    }

    function rang(id) {
        return Parametres.rang("reglages", id);
    }
    function montre(id) {
        return Parametres.montre("reglages", id);
    }
    function watts(w) {
        return w.toFixed(1).replace(".", ",") + " W";
    }
    readonly property var adaptateur: Bluetooth.defaultAdapter

    readonly property var appareilWifi: {
        const devs = Networking.devices.values;
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wifi)
                return devs[i];
        }
        return null;
    }

    readonly property var reseauxWifi: {
        if (!appareilWifi || !Networking.wifiEnabled)
            return [];
        const vus = {};
        const liste = [];
        const bruts = appareilWifi.networks.values;
        for (let i = 0; i < bruts.length; i++) {
            const r = bruts[i];
            if (!r.name || r.name === "")
                continue;
            const prec = vus[r.name];
            if (!prec || r.connected || (!prec.connected && r.signalStrength > prec.signalStrength))
                vus[r.name] = r;
        }
        for (const k in vus)
            liste.push(vus[k]);
        liste.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
        return liste;
    }

    readonly property string ssidConnecte: {
        for (let i = 0; i < reseauxWifi.length; i++) {
            if (reseauxWifi[i].connected)
                return reseauxWifi[i].name;
        }
        return Networking.wifiEnabled ? "Déconnecté" : "Désactivé";
    }

    readonly property var appareilsBt: {
        if (!adaptateur || !adaptateur.enabled)
            return [];
        const liste = adaptateur.devices.values.filter(d => d.paired || d.connected);
        liste.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            return (a.name || a.deviceName).localeCompare(b.name || b.deviceName);
        });
        return liste;
    }

    readonly property string sousTitreBt: {
        if (!adaptateur)
            return "Indisponible";
        if (!adaptateur.enabled)
            return "Désactivé";
        const connectes = appareilsBt.filter(d => d.connected);
        if (connectes.length === 1)
            return connectes[0].name || connectes[0].deviceName;
        if (connectes.length > 1)
            return connectes.length + " connectés";
        return "Activé";
    }

    readonly property var sortiesAudio: Pipewire.nodes.values.filter(n => n.audio !== null && n.isSink && !n.isStream)
    readonly property var fluxAudio: Pipewire.nodes.values.filter(n => n.audio !== null && n.isSink && n.isStream)

    readonly property int hauteurBarre: Theme.hauteurBarre
    property real luminosite: 0
    property bool aLuminosite: false
    property bool modeNuit: false
    property real luminositeEnvoyee: -1

    function basculerSousMenu(nom) {
        reseauMdp = null;
        afficherMdp = false;
        erreurWifi = "";
        sousMenu = (sousMenu === nom) ? "" : nom;
    }

    function ouvrirKcm(module) {
        Etat.fermer();
        Etat.lancerAppli(["systemsettings", module]);
    }

    function nomNoeud(n) {
        if (!n)
            return "";
        return n.nickname || n.description || n.name || "Périphérique";
    }

    function nomFlux(n) {
        if (!n)
            return "";
        const p = n.properties || {};
        return p["application.name"] || n.description || n.name || "Application";
    }

    function iconeSignal(force) {
        if (force >= 0.75) return "network_wifi";
        if (force >= 0.5) return "network_wifi_3_bar";
        if (force >= 0.25) return "network_wifi_2_bar";
        return "network_wifi_1_bar";
    }

    function formaterDuree(secondes) {
        const s = Math.round(secondes || 0);
        if (s < 60)
            return "";
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        return h > 0 ? (h + " h " + (m < 10 ? "0" : "") + m) : (m + " min");
    }

    function texteBatterie() {
        if (!batterie)
            return "";
        const pct = Math.round((batterie.percentage ?? 0) * 100) + " %";
        const w = Batterie.puissance > 0.1 ? " · " + watts(Batterie.puissance) : "";
        if (Batterie.enCharge) {
            const d = formaterDuree(Batterie.finChargeS);
            return pct + (d ? " · " + Batterie.seuilCharge + " % dans " + d : " · En charge") + w;
        }
        if (Batterie.surBatterie) {
            const d = formaterDuree(Batterie.autonomieS);
            return pct + (d ? " · " + d + " restantes" : " · Sur batterie") + w;
        }
        return pct + " · Secteur";
    }

    function nomProfil(p) {
        if (p === PowerProfile.PowerSaver) return "Économie";
        if (p === PowerProfile.Performance) return "Perf.";
        return "Équilibré";
    }

    Behavior on progression {
        NumberAnimation {
            duration: racine.ouvert ? Theme.dureeLente : Theme.dureeNormale * 0.65
            easing.type: racine.ouvert ? (Theme.niveauAnim >= 2 || Theme.courbeImposee ? Theme.courbe : Easing.BezierSpline) : Easing.InOutCubic
            easing.bezierCurve: Theme.courbeEmphase.bezierCurve
            easing.overshoot: Theme.rebond
        }
    }

    function etape(i) {
        if (Theme.niveauAnim < 3)
            return 1;
        return Math.max(0, Math.min(1, (progression - 0.2 - i * 0.07) / 0.45));
    }

    readonly property int largeurBouton: 34
    readonly property int margeBouton: Theme.espaceMoyen

    visible: progression > 0.001
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    margins.top: Theme.barreEnBas ? 0 : hauteurBarre
    margins.bottom: Theme.barreEnBas ? hauteurBarre : 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "basti-reglages"
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Component.onCompleted: {
        if (ouvert) {
            lireLuminosite.running = true;
            lireNuit.running = true;
            Qt.callLater(() => { racine.progression = Qt.binding(() => racine.ouvert ? 1 : 0); });
        } else {
            racine.progression = Qt.binding(() => racine.ouvert ? 1 : 0);
        }
    }

    onOuvertChanged: {
        if (ouvert) {
            lireLuminosite.running = true;
            lireNuit.running = true;
        } else {
            sousMenu = "";
            reseauMdp = null;
            afficherMdp = false;
            erreurWifi = "";
            for (let i = 0; i < puissance.children.length; i++)
                puissance.children[i].reinitialiser?.();
        }
    }

    readonly property bool scanWifiActif: ouvert && sousMenu === "wifi" && Networking.wifiEnabled
    onScanWifiActifChanged: {
        if (appareilWifi)
            appareilWifi.scannerEnabled = scanWifiActif;
    }
    onAppareilWifiChanged: {
        if (appareilWifi)
            appareilWifi.scannerEnabled = scanWifiActif;
    }

    PwObjectTracker {
        objects: {
            const liste = [];
            if (racine.sortie) liste.push(racine.sortie);
            if (racine.micro) liste.push(racine.micro);
            if (racine.sousMenu === "son") {
                for (let i = 0; i < racine.fluxAudio.length; i++)
                    liste.push(racine.fluxAudio[i]);
            }
            return liste;
        }
    }

    Process {
        id: lireLuminosite

        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const champs = text.trim().split(",");
                const lu = parseInt(champs[3]) / 100;
                if (champs.length >= 5 && isFinite(lu)) {   // NaN !== NaN relancerait l'écriture sans fin
                    racine.aLuminosite = true;
                    racine.luminosite = lu;
                }
            }
        }
    }

    Process {
        id: ecrireLuminosite

        onExited: {
            if (racine.luminositeEnvoyee !== racine.luminosite)
                racine.envoyerLuminosite();
        }
    }

    function envoyerLuminosite() {
        if (ecrireLuminosite.running || !isFinite(luminosite))
            return;
        luminositeEnvoyee = luminosite;
        ecrireLuminosite.command = ["brightnessctl", "-c", "backlight", "set", Math.max(1, Math.round(luminosite * 100)) + "%"];
        ecrireLuminosite.running = true;
    }

    Process {
        id: lireNuit

        command: ["kreadconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active"]
        stdout: StdioCollector {
            onStreamFinished: racine.modeNuit = text.trim() === "true"
        }
    }

    Process { id: ecrireNuit }

    Process {
        id: recharger
        command: ["dbus-send", "--session", "--dest=org.kde.KWin", "--type=method_call", "/KWin", "org.kde.KWin.reconfigure"]
    }

    function definirNuit(actif) {
        modeNuit = actif;
        ecrireNuit.command = ["kwriteconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active", actif ? "true" : "false"];
        ecrireNuit.running = true;
    }

    Connections {
        target: ecrireNuit
        function onExited() { recharger.running = true; }
    }

    function executer(commande) {
        Etat.fermer();
        Quickshell.execDetached(commande);
    }

    readonly property var commandeDeconnexion: ["dbus-send", "--session", "--dest=org.kde.Shutdown", "--type=method_call", "/Shutdown", "org.kde.Shutdown.logout"]

    Voile {
        id: voile
        progression: racine.progression
    }

    BackgroundEffect.blurRegion: voile.flou ? regionVoile : regionVide

    Region { id: regionVoile; item: voile }
    Region { id: regionVide; width: 0; height: 0 }

    MouseArea {
        anchors.fill: parent
        onClicked: Etat.fermer()
    }

    Item {
        id: zone

        anchors.fill: parent
        focus: racine.ouvert
        Keys.onEscapePressed: {
            if (racine.reseauMdp) {
                racine.reseauMdp = null;
                racine.afficherMdp = false;
                zone.forceActiveFocus();
            } else if (racine.sousMenu !== "") {
                racine.sousMenu = "";
            } else {
                Etat.fermer();
            }
        }

        Shape {
            // en zoom, le raccord suit le bord visible du panneau
            x: panneau.x + panneau.width * (1 - panneau.facteur) - Theme.rayonGrand
            y: Theme.barreEnBas ? zone.height - height : 0
            transform: Scale {
                origin.y: Theme.rayonGrand / 2
                yScale: Theme.barreEnBas ? -1 : 1
            }
            width: Theme.rayonGrand
            height: Theme.rayonGrand
            opacity: Math.max(0, Math.min(1, Theme.animPanneaux === "fondu" ? racine.progression
                : Theme.animPanneaux === "zoom" ? (racine.progression - 0.8) * 5 : (racine.progression - 0.4) * 2.5))
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: Theme.surface
                startX: 0
                startY: 0
                PathLine { x: Theme.rayonGrand; y: 0 }
                PathLine { x: Theme.rayonGrand; y: Theme.rayonGrand }
                PathArc {
                    x: 0; y: 0
                    radiusX: Theme.rayonGrand; radiusY: Theme.rayonGrand
                    direction: PathArc.Counterclockwise
                }
            }
        }

        Item {
            id: panneau

            readonly property int largeurPleine: 372
            readonly property real p: racine.progression
            readonly property real hauteurMax: Math.max(200, zone.height - 16)
            readonly property real hauteurPleine: Math.min(hauteurMax, contenu.implicitHeight + 2 * Theme.espaceGrand)

            readonly property string style: Theme.animPanneaux
            readonly property bool morphing: style === "morphing"
            readonly property bool seDeplie: style === "deplie" || morphing
            readonly property real recul: style === "glisse" ? hauteurPleine * Math.max(0, 1 - p) : 0
            readonly property real facteur: style === "zoom" ? 0.8 + 0.2 * p : 1

            anchors.right: parent.right
            anchors.rightMargin: morphing ? Math.max(0, racine.margeBouton * (1 - p)) : 0
            width: morphing ? racine.largeurBouton + (largeurPleine - racine.largeurBouton) * p : largeurPleine
            height: seDeplie ? Math.max(0, hauteurPleine * p)
                : style === "glisse" ? hauteurPleine * Math.max(1, p) : hauteurPleine
            y: Theme.barreEnBas ? zone.height - height + recul : -recul
            opacity: Math.max(0, Math.min(1, seDeplie ? p * 4 : p))
            clip: true
            transform: Scale {
                origin.x: panneau.width
                origin.y: Theme.barreEnBas ? panneau.height : 0
                xScale: panneau.facteur
                yScale: panneau.facteur
            }

            Behavior on height {
                enabled: racine.ouvert && racine.progression > 0.99
                NumberAnimation { id: animationHauteur; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }

            Rectangle {
                y: Theme.barreEnBas ? 0 : -Theme.rayonGrand
                width: parent.width
                height: parent.height + Theme.rayonGrand
                radius: Theme.rayonGrand
                color: Theme.surface
                border.width: Theme.epaisseurBordure
                border.color: Theme.couleurBordure
            }

            MouseArea { anchors.fill: parent }

            Flickable {
                x: panneau.width - panneau.largeurPleine + Theme.espaceGrand
                // barre en bas : contenu fixe à l'écran pendant que le panneau monte
                y: Theme.espaceGrand + (Theme.barreEnBas && !animationHauteur.running ? panneau.height - panneau.hauteurPleine : 0)
                width: panneau.largeurPleine - 2 * Theme.espaceGrand
                height: Math.max(0, (Theme.barreEnBas ? panneau.hauteurPleine : panneau.height) - 2 * Theme.espaceGrand)
                contentHeight: contenu.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                GridLayout {
                    id: contenu

                    width: parent.width
                    columns: 1
                    rowSpacing: Theme.espaceMoyen

                    // --- SON ---
                    Curseur {
                        Layout.row: racine.rang("son") * 3
                        Layout.fillWidth: true
                        opacity: racine.etape(racine.rang("son"))
                        transform: Translate { y: (1 - racine.etape(racine.rang("son"))) * 14 }
                        bulle: "volume"
                        icone: racine.sortie?.audio?.muted ? "volume_off" : ((racine.sortie?.audio?.volume ?? 0) < 0.4 ? "volume_down" : "volume_up")
                        valeur: racine.sortie?.audio?.volume ?? 0
                        grise: racine.sortie?.audio?.muted ?? false
                        visible: racine.montre("son") && (racine.sortie !== null && racine.sortie.audio !== null)
                        aMenu: true
                        ouvert: racine.sousMenu === "son"
                        onChange: v => {
                            if (racine.sortie?.audio)
                                racine.sortie.audio.volume = v;
                        }
                        onBasculeIcone: {
                            if (racine.sortie?.audio)
                                racine.sortie.audio.muted = !racine.sortie.audio.muted;
                        }
                        onMenu: racine.basculerSousMenu("son")
                        onClicDroit: racine.ouvrirKcm("kcm_pulseaudio")
                    }

                    // sous-menu Son (sorties, micro, applis)
                    Rectangle {
                        Layout.row: racine.rang("son") * 3 + 1
                        Layout.fillWidth: true
                        visible: racine.montre("son") && (racine.sousMenu === "son")
                        implicitHeight: colSon.implicitHeight + 20
                        radius: Theme.rayonMoyen
                        color: Theme.surfaceContainer
                        border.width: 1
                        border.color: Theme.outlineVariant

                        ColumnLayout {
                            id: colSon
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            Text {
                                text: "Sortie audio"
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            Repeater {
                                model: racine.sortiesAudio

                                Rectangle {
                                    required property var modelData
                                    readonly property bool estActif: racine.sortie !== null && modelData.id === racine.sortie.id

                                    Layout.fillWidth: true
                                    implicitHeight: 34
                                    radius: Theme.rayonPetit
                                    color: estActif ? Theme.primaryContainer : (maSortie.containsMouse ? Theme.surfaceContainerHigh : "transparent")

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 8

                                        Text {
                                            textFormat: Text.PlainText
                                            text: estActif ? "check_circle" : "speaker"
                                            color: estActif ? Theme.surPrimaryContainer : Theme.texteSecondaire
                                            font.family: Theme.policeIcones
                                            font.pixelSize: Theme.px(18)
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: racine.nomNoeud(modelData)
                                            textFormat: Text.PlainText
                                            color: estActif ? Theme.surPrimaryContainer : Theme.texte
                                            font.family: Theme.policeTexte
                                            font.pixelSize: Theme.px(12)
                                            elide: Text.ElideRight
                                            renderType: Text.NativeRendering
                                        }
                                    }

                                    MouseArea {
                                        id: maSortie
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Pipewire.preferredDefaultAudioSink = modelData
                                    }
                                }
                            }

                            // Micro
                            Text {
                                visible: racine.micro !== null && racine.micro.audio !== null
                                Layout.topMargin: 4
                                text: "Microphone"
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            Curseur {
                                Layout.fillWidth: true
                                implicitHeight: 36
                                visible: racine.micro !== null && racine.micro.audio !== null
                                bulle: "micro"
                                icone: racine.micro?.audio?.muted ? "mic_off" : "mic"
                                valeur: racine.micro?.audio?.volume ?? 0
                                grise: racine.micro?.audio?.muted ?? false
                                onChange: v => {
                                    if (racine.micro?.audio)
                                        racine.micro.audio.volume = v;
                                }
                                onBasculeIcone: {
                                    if (racine.micro?.audio)
                                        racine.micro.audio.muted = !racine.micro.audio.muted;
                                }
                            }

                            // Applications audio actives
                            Text {
                                visible: racine.fluxAudio.length > 0
                                Layout.topMargin: 4
                                text: "Applications"
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            Repeater {
                                model: racine.fluxAudio

                                ColumnLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: racine.nomFlux(modelData)
                                        textFormat: Text.PlainText
                                        color: Theme.texte
                                        font.family: Theme.policeTexte
                                        font.pixelSize: Theme.px(11)
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                        renderType: Text.NativeRendering
                                    }

                                    Curseur {
                                        Layout.fillWidth: true
                                        implicitHeight: 32
                                        icone: modelData.audio?.muted ? "volume_off" : "music_note"
                                        valeur: modelData.audio?.volume ?? 0
                                        grise: modelData.audio?.muted ?? false
                                        onChange: v => { if (modelData.audio) modelData.audio.volume = v; }
                                        onBasculeIcone: { if (modelData.audio) modelData.audio.muted = !modelData.audio.muted; }
                                    }
                                }
                            }

                            // Lien paramètres audio KDE
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                implicitHeight: 30
                                radius: Theme.rayonPetit
                                color: maParamSon.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8

                                    Text {
                                        text: "tune"
                                        color: Theme.primary
                                        font.family: Theme.policeIcones
                                        font.pixelSize: Theme.px(16)
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Paramètres audio avancés…"
                                        color: Theme.primary
                                        font.family: Theme.policeTexte
                                        font.pixelSize: Theme.px(12)
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                }

                                MouseArea {
                                    id: maParamSon
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: racine.ouvrirKcm("kcm_pulseaudio")
                                }
                            }
                        }
                    }

                    // --- LUMINOSITÉ ---
                    Curseur {
                        bulle: "luminosite"
                        Layout.row: racine.rang("luminosite") * 3
                        Layout.fillWidth: true
                        visible: racine.montre("luminosite") && (racine.aLuminosite)
                        opacity: racine.etape(racine.rang("luminosite"))
                        transform: Translate { y: (1 - racine.etape(racine.rang("luminosite"))) * 14 }
                        icone: "brightness_6"
                        valeur: racine.luminosite
                        aMenu: true
                        iconeMenu: "more_horiz"
                        onChange: v => {
                            racine.luminosite = v;
                            racine.envoyerLuminosite();
                        }
                        onMenu: racine.ouvrirKcm("kcm_kscreen")
                        onClicDroit: racine.ouvrirKcm("kcm_kscreen")
                    }

                    // --- TUILES 2x2 ---
                    GridLayout {
                        Layout.row: racine.rang("tuiles") * 3
                        visible: racine.montre("tuiles")
                        Layout.fillWidth: true
                        opacity: racine.etape(racine.rang("tuiles"))
                        transform: Translate { y: (1 - racine.etape(racine.rang("tuiles"))) * 14 }
                        columns: 2
                        columnSpacing: Theme.espaceMoyen
                        rowSpacing: Theme.espaceMoyen

                        Tuile {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: Networking.wifiEnabled ? "wifi" : "wifi_off"
                            bulle: "wifi"
                            etiquette: "Wi-Fi"
                            sousTitre: racine.ssidConnecte
                            active: Networking.wifiEnabled
                            aMenu: true
                            ouvert: racine.sousMenu === "wifi"
                            onClique: Networking.wifiEnabled = !Networking.wifiEnabled
                            onMenu: racine.basculerSousMenu("wifi")
                            onClicDroit: racine.ouvrirKcm("kcm_networkmanagement")
                        }

                        Tuile {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: racine.adaptateur?.enabled ? "bluetooth" : "bluetooth_disabled"
                            bulle: "bluetooth"
                            etiquette: "Bluetooth"
                            sousTitre: racine.sousTitreBt
                            active: racine.adaptateur?.enabled ?? false
                            disponible: racine.adaptateur !== null
                            aMenu: true
                            ouvert: racine.sousMenu === "bluetooth"
                            onClique: racine.adaptateur.enabled = !racine.adaptateur.enabled
                            onMenu: racine.basculerSousMenu("bluetooth")
                            onClicDroit: racine.ouvrirKcm("kcm_bluetooth")
                        }

                        Tuile {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: Notifs.nePasDeranger ? "notifications_off" : "notifications"
                            bulle: "silence"
                            etiquette: "Ne pas déranger"
                            sousTitre: Notifs.nePasDeranger ? "Activé" : "Désactivé"
                            active: Notifs.nePasDeranger
                            onClique: Notifs.basculerNePasDeranger()
                            onClicDroit: racine.ouvrirKcm("kcm_notifications")
                        }

                        Tuile {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: "nightlight"
                            etiquette: "Mode nuit"
                            sousTitre: racine.modeNuit ? "Activé" : "Désactivé"
                            active: racine.modeNuit
                            aMenu: true
                            iconeMenu: "more_horiz"
                            onClique: racine.definirNuit(!racine.modeNuit)
                            onMenu: racine.ouvrirKcm("kcm_nightlight")
                            onClicDroit: racine.ouvrirKcm("kcm_nightlight")
                        }

                        Tuile {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            visible: Parametres.valeur("reglagesRapides.cafeine")
                            icone: "coffee"
                            bulle: "cafeine"
                            etiquette: "Caféine"
                            sousTitre: Etat.cafeineTexte
                            active: Etat.cafeine
                            aMenu: true
                            ouvert: racine.sousMenu === "cafeine"
                            onClique: Etat.basculerCafeine()
                            onMenu: racine.basculerSousMenu("cafeine")
                        }

                        Tuile {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            visible: Parametres.valeur("reglagesRapides.avion")
                            icone: "flight"
                            bulle: "avion"
                            etiquette: "Mode avion"
                            sousTitre: Etat.modeAvion ? "Activé" : "Désactivé"
                            active: Etat.modeAvion
                            onClique: Etat.basculerAvion()
                        }
                    }

                    // --- SOUS-MENU CAFÉINE ---
                    Rectangle {
                        Layout.row: racine.rang("tuiles") * 3 + 1
                        Layout.fillWidth: true
                        visible: racine.montre("tuiles") && racine.sousMenu === "cafeine"
                        implicitHeight: dureesCafeine.implicitHeight + 20
                        radius: Theme.rayonMoyen
                        color: Theme.surfaceContainer
                        border.width: 1
                        border.color: Theme.outlineVariant

                        Segments {
                            id: dureesCafeine
                            x: 10
                            y: 10
                            largeurMax: parent.width - 20
                            modele: [{ "v": 0, "t": "Sans limite" }, { "v": 30, "t": "30 min" }, { "v": 60, "t": "1 h" }, { "v": 120, "t": "2 h" }]
                            valeur: Etat.cafeine ? Etat.cafeineMinutes : -1
                            onChoisi: v => Etat.activerCafeine(v)
                        }
                    }

                    // --- SOUS-MENU WI-FI ---
                    Rectangle {
                        Layout.row: racine.rang("tuiles") * 3 + 1
                        Layout.fillWidth: true
                        visible: racine.montre("tuiles") && (racine.sousMenu === "wifi")
                        implicitHeight: colWifi.implicitHeight + 20
                        radius: Theme.rayonMoyen
                        color: Theme.surfaceContainer
                        border.width: 1
                        border.color: Theme.outlineVariant

                        ColumnLayout {
                            id: colWifi
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            Text {
                                textFormat: Text.PlainText
                                text: Networking.wifiEnabled ? "Réseaux Wi-Fi" : "Wi-Fi désactivé"
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            Rectangle {
                                visible: racine.erreurWifi !== ""
                                Layout.fillWidth: true
                                implicitHeight: txtErrWifi.implicitHeight + 12
                                radius: Theme.rayonPetit
                                color: Theme.errorContainer

                                Text {
                                    id: txtErrWifi
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    textFormat: Text.PlainText
                                    text: racine.erreurWifi
                                    color: Theme.surErrorContainer
                                    font.family: Theme.policeTexte
                                    font.pixelSize: Theme.px(11)
                                    wrapMode: Text.WordWrap
                                    renderType: Text.NativeRendering
                                }
                            }

                            // saisie mot de passe si réseau protégé inconnu
                            Rectangle {
                                visible: racine.reseauMdp !== null
                                Layout.fillWidth: true
                                implicitHeight: 74
                                radius: Theme.rayonPetit
                                color: Theme.surfaceContainerHigh

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 6

                                    Text {
                                        text: racine.reseauMdp ? ("Mot de passe pour " + racine.reseauMdp.name) : ""
                                        textFormat: Text.PlainText
                                        color: Theme.texte
                                        font.family: Theme.policeTexte
                                        font.pixelSize: Theme.px(11)
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                        renderType: Text.NativeRendering
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 30
                                            radius: Theme.rayonPetit
                                            color: Theme.surface
                                            border.width: 1
                                            border.color: champMdp.activeFocus ? Theme.primary : Theme.outlineVariant

                                            TextInput {
                                                id: champMdp
                                                anchors.fill: parent
                                                anchors.leftMargin: 8
                                                anchors.rightMargin: 30
                                                verticalAlignment: TextInput.AlignVCenter
                                                echoMode: racine.afficherMdp ? TextInput.Normal : TextInput.Password
                                                color: Theme.texte
                                                font.family: Theme.policeTexte
                                                font.pixelSize: Theme.px(12)
                                                renderType: Text.NativeRendering
                                                clip: true
                                                onAccepted: {
                                                    if (racine.reseauMdp && text.length > 0) {
                                                        racine.erreurWifi = "";
                                                        racine.reseauEnCours = racine.reseauMdp;
                                                        racine.reseauMdp.connectWithPsk(text);
                                                        text = "";
                                                        racine.reseauMdp = null;
                                                        racine.afficherMdp = false;
                                                        zone.forceActiveFocus();
                                                    }
                                                }
                                                Keys.onEscapePressed: {
                                                    text = "";
                                                    racine.reseauMdp = null;
                                                    racine.afficherMdp = false;
                                                    zone.forceActiveFocus();
                                                }
                                            }

                                            Item {
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 28
                                                height: 28

                                                Text {
                                                    anchors.centerIn: parent
                                                    textFormat: Text.PlainText
                                                    text: racine.afficherMdp ? "visibility_off" : "visibility"
                                                    color: Theme.texteSecondaire
                                                    font.family: Theme.policeIcones
                                                    font.pixelSize: Theme.px(16)
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: racine.afficherMdp = !racine.afficherMdp
                                                }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 30
                                            implicitHeight: 30
                                            radius: Theme.rayonPetit
                                            color: Theme.surfaceContainerHighest

                                            Text {
                                                anchors.centerIn: parent
                                                text: "close"
                                                color: Theme.texteSecondaire
                                                font.family: Theme.policeIcones
                                                font.pixelSize: Theme.px(17)
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    champMdp.text = "";
                                                    racine.reseauMdp = null;
                                                    racine.afficherMdp = false;
                                                    zone.forceActiveFocus();
                                                }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 30
                                            implicitHeight: 30
                                            radius: Theme.rayonPetit
                                            color: Theme.primary

                                            Text {
                                                anchors.centerIn: parent
                                                text: "arrow_forward"
                                                color: Theme.surPrimary
                                                font.family: Theme.policeIcones
                                                font.pixelSize: Theme.px(18)
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: champMdp.accepted()
                                            }
                                        }
                                    }
                                }
                            }

                            Flickable {
                                visible: racine.reseauxWifi.length > 0
                                Layout.fillWidth: true
                                implicitHeight: Math.min(listeWifi.implicitHeight, 224)
                                contentHeight: listeWifi.implicitHeight
                                clip: true
                                interactive: contentHeight > height
                                boundsBehavior: Flickable.StopAtBounds

                                ColumnLayout {
                                    id: listeWifi
                                    width: parent.width
                                    spacing: 4

                                    Repeater {
                                        model: racine.reseauxWifi

                                        Rectangle {
                                            required property var modelData
                                            readonly property bool estOuvert: modelData.security === WifiSecurityType.Open
                                            readonly property bool estEap: modelData.security === WifiSecurityType.Wpa2Eap
                                                || modelData.security === WifiSecurityType.WpaEap
                                                || modelData.security === WifiSecurityType.Wpa3SuiteB192

                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            radius: Theme.rayonPetit
                                            color: modelData.connected ? Theme.primaryContainer : (maWifi.containsMouse ? Theme.surfaceContainerHigh : "transparent")

                                            MouseArea {
                                                id: maWifi
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    racine.erreurWifi = "";
                                                    if (modelData.connected) {
                                                        modelData.disconnect();
                                                    } else if (modelData.known || estOuvert) {
                                                        racine.reseauEnCours = modelData;
                                                        modelData.connect();
                                                    } else if (estEap) {
                                                        racine.ouvrirKcm("kcm_networkmanagement");
                                                    } else {
                                                        racine.reseauMdp = modelData;
                                                        racine.afficherMdp = false;
                                                        champMdp.text = "";
                                                        champMdp.forceActiveFocus();
                                                    }
                                                }
                                            }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 8
                                                anchors.rightMargin: 8
                                                spacing: 8

                                                Text {
                                                    textFormat: Text.PlainText
                                                    text: racine.iconeSignal(modelData.signalStrength)
                                                    color: modelData.connected ? Theme.surPrimaryContainer : Theme.texteSecondaire
                                                    font.family: Theme.policeIcones
                                                    font.pixelSize: Theme.px(18)
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: modelData.name
                                                    textFormat: Text.PlainText
                                                    color: modelData.connected ? Theme.surPrimaryContainer : Theme.texte
                                                    font.family: Theme.policeTexte
                                                    font.pixelSize: Theme.px(12)
                                                    font.weight: modelData.connected ? Font.Medium : Font.Normal
                                                    elide: Text.ElideRight
                                                    renderType: Text.NativeRendering
                                                }

                                                Text {
                                                    visible: !estOuvert && !modelData.connected
                                                    text: "lock"
                                                    color: Theme.texteSecondaire
                                                    font.family: Theme.policeIcones
                                                    font.pixelSize: Theme.px(14)
                                                }

                                                Text {
                                                    visible: modelData.connected || modelData.stateChanging
                                                    textFormat: Text.PlainText
                                                    text: modelData.stateChanging ? "…" : "Connecté"
                                                    color: modelData.connected ? Theme.surPrimaryContainer : Theme.texteSecondaire
                                                    font.family: Theme.policeTexte
                                                    font.pixelSize: Theme.px(10)
                                                    renderType: Text.NativeRendering
                                                }

                                                Item {
                                                    readonly property bool enConf: racine.confirmerOubliWifi === modelData.name
                                                    visible: modelData.known
                                                    implicitWidth: enConf ? 58 : 24
                                                    implicitHeight: 24

                                                    Text {
                                                        anchors.centerIn: parent
                                                        textFormat: Text.PlainText
                                                        text: parent.enConf ? "Oublier ?" : "delete_outline"
                                                        color: parent.enConf || maOublier.containsMouse ? Theme.error : (modelData.connected ? Theme.surPrimaryContainer : Theme.texteSecondaire)
                                                        font.family: parent.enConf ? Theme.policeTexte : Theme.policeIcones
                                                        font.pixelSize: Theme.px(parent.enConf ? 10 : 16)
                                                        font.weight: parent.enConf ? Font.Medium : Font.Normal
                                                        renderType: Text.NativeRendering
                                                    }

                                                    MouseArea {
                                                        id: maOublier
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            if (racine.confirmerOubliWifi === modelData.name) {
                                                                racine.confirmerOubliWifi = "";
                                                                modelData.forget();
                                                            } else {
                                                                racine.confirmerOubliWifi = modelData.name;
                                                                resetConfirmerOubli.restart();
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: Networking.wifiEnabled && racine.reseauxWifi.length === 0
                                text: "Recherche de réseaux…"
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(12)
                                renderType: Text.NativeRendering
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                implicitHeight: 30
                                radius: Theme.rayonPetit
                                color: maParamWifi.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8

                                    Text { text: "settings"; color: Theme.primary; font.family: Theme.policeIcones; font.pixelSize: Theme.px(16) }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Paramètres réseau complets…"
                                        color: Theme.primary
                                        font.family: Theme.policeTexte
                                        font.pixelSize: Theme.px(12)
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                }

                                MouseArea {
                                    id: maParamWifi
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: racine.ouvrirKcm("kcm_networkmanagement")
                                }
                            }
                        }
                    }

                    // --- SOUS-MENU BLUETOOTH ---
                    Rectangle {
                        Layout.row: racine.rang("tuiles") * 3 + 2
                        Layout.fillWidth: true
                        visible: racine.montre("tuiles") && (racine.sousMenu === "bluetooth")
                        implicitHeight: colBt.implicitHeight + 20
                        radius: Theme.rayonMoyen
                        color: Theme.surfaceContainer
                        border.width: 1
                        border.color: Theme.outlineVariant

                        ColumnLayout {
                            id: colBt
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            Text {
                                textFormat: Text.PlainText
                                text: racine.adaptateur?.enabled ? "Appareils Bluetooth" : "Bluetooth désactivé"
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            Repeater {
                                model: racine.appareilsBt.slice(0, 7)

                                Rectangle {
                                    required property var modelData
                                    readonly property bool enCours: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting

                                    Layout.fillWidth: true
                                    implicitHeight: 36
                                    radius: Theme.rayonPetit
                                    color: modelData.connected ? Theme.primaryContainer : (maBt.containsMouse ? Theme.surfaceContainerHigh : "transparent")

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 8

                                        Text {
                                            textFormat: Text.PlainText
                                            text: modelData.connected ? "bluetooth_connected" : "bluetooth"
                                            color: modelData.connected ? Theme.surPrimaryContainer : Theme.texteSecondaire
                                            font.family: Theme.policeIcones
                                            font.pixelSize: Theme.px(18)
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.name || modelData.deviceName || modelData.address
                                            textFormat: Text.PlainText
                                            color: modelData.connected ? Theme.surPrimaryContainer : Theme.texte
                                            font.family: Theme.policeTexte
                                            font.pixelSize: Theme.px(12)
                                            font.weight: modelData.connected ? Font.Medium : Font.Normal
                                            elide: Text.ElideRight
                                            renderType: Text.NativeRendering
                                        }

                                        Text {
                                            visible: modelData.batteryAvailable
                                            textFormat: Text.PlainText
                                            text: Math.round(modelData.battery * 100) + " %"
                                            color: modelData.connected ? Theme.surPrimaryContainer : Theme.texteSecondaire
                                            font.family: Theme.policeTexte
                                            font.pixelSize: Theme.px(10)
                                            renderType: Text.NativeRendering
                                        }

                                        Text {
                                            visible: enCours
                                            text: "…"
                                            color: Theme.texteSecondaire
                                            font.family: Theme.policeTexte
                                            font.pixelSize: Theme.px(11)
                                            renderType: Text.NativeRendering
                                        }
                                    }

                                    MouseArea {
                                        id: maBt
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (modelData.connected)
                                                modelData.disconnect();
                                            else
                                                modelData.connect();
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: (racine.adaptateur?.enabled ?? false) && racine.appareilsBt.length === 0
                                text: "Aucun appareil appairé"
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(12)
                                renderType: Text.NativeRendering
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                implicitHeight: 30
                                radius: Theme.rayonPetit
                                color: maParamBt.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8

                                    Text { text: "settings"; color: Theme.primary; font.family: Theme.policeIcones; font.pixelSize: Theme.px(16) }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Gérer / appairer en Bluetooth…"
                                        color: Theme.primary
                                        font.family: Theme.policeTexte
                                        font.pixelSize: Theme.px(12)
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                }

                                MouseArea {
                                    id: maParamBt
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: racine.ouvrirKcm("kcm_bluetooth")
                                }
                            }
                        }
                    }

                    // --- NOTIFICATIONS ---
                    CentreNotifs {
                        Layout.row: racine.rang("notifications") * 3
                        visible: racine.montre("notifications")
                        Layout.fillWidth: true
                        opacity: racine.etape(racine.rang("notifications"))
                        transform: Translate { y: (1 - racine.etape(racine.rang("notifications"))) * 14 }
                    }

                    // --- BATTERIE & ÉNERGIE ---
                    Rectangle {
                        Layout.row: racine.rang("batterie") * 3
                        Layout.fillWidth: true
                        visible: racine.montre("batterie") && (racine.aBatterie)
                        opacity: racine.etape(racine.rang("batterie"))
                        implicitHeight: 44
                        radius: Theme.rayonMoyen
                        color: racine.sousMenu === "batterie" ? Theme.primaryContainer : (maBat.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)

                        Behavior on color {
                            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                textFormat: Text.PlainText
                                text: racine.batterie?.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_full"
                                color: racine.sousMenu === "batterie" ? Theme.surPrimaryContainer : Theme.primary
                                font.family: Theme.policeIcones
                                font.pixelSize: Theme.px(20)
                            }

                            Text {
                                Layout.fillWidth: true
                                textFormat: Text.PlainText
                                text: racine.texteBatterie()
                                color: racine.sousMenu === "batterie" ? Theme.surPrimaryContainer : Theme.texte
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(12)
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                renderType: Text.NativeRendering
                            }

                            Text {
                                textFormat: Text.PlainText
                                text: racine.nomProfil(PowerProfiles.profile)
                                color: racine.sousMenu === "batterie" ? Qt.alpha(Theme.surPrimaryContainer, 0.85) : Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                renderType: Text.NativeRendering
                            }

                            Text {
                                text: "chevron_right"
                                color: racine.sousMenu === "batterie" ? Theme.surPrimaryContainer : Theme.texteSecondaire
                                font.family: Theme.policeIcones
                                font.pixelSize: Theme.px(18)
                                rotation: racine.sousMenu === "batterie" ? 90 : 0

                                Behavior on rotation {
                                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
                                }
                            }
                        }

                        MouseArea {
                            id: maBat
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton)
                                    racine.ouvrirKcm("kcm_powerdevilprofilesconfig");
                                else
                                    racine.basculerSousMenu("batterie");
                            }
                        }
                    }

                    // --- BATTERIE DES PÉRIPHÉRIQUES ---
                    Column {
                        Layout.row: racine.rang("batterie") * 3 + 2
                        Layout.fillWidth: true
                        visible: racine.montre("batterie") && Parametres.valeur("reglagesRapides.peripheriques") && Batterie.peripheriques.length > 0
                        opacity: racine.etape(racine.rang("batterie"))
                        spacing: 4

                        Repeater {
                            model: Batterie.peripheriques

                            Item {
                                id: appareil
                                required property var modelData
                                width: parent.width
                                height: 32

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.rayonMoyen
                                    color: Theme.surfaceContainerHigh
                                }
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 8

                                    Text {
                                        textFormat: Text.PlainText
                                        text: Batterie.iconesPeripherique[appareil.modelData.type] ?? "devices_other"
                                        color: Theme.primary
                                        font.family: Theme.policeIcones
                                        font.pixelSize: Theme.px(17)
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        textFormat: Text.PlainText
                                        text: appareil.modelData.model || "Périphérique"
                                        elide: Text.ElideRight
                                        color: Theme.texte
                                        font.family: Theme.policeTexte
                                        font.pixelSize: Theme.px(12)
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        textFormat: Text.PlainText
                                        text: Math.round(appareil.modelData.percentage * 100) + " %"
                                        color: Theme.texteSecondaire
                                        font.family: Theme.policeTexte
                                        font.pixelSize: Theme.px(12)
                                        renderType: Text.NativeRendering
                                    }
                                }
                                PastilleBulle { type: "souris"; visible: appareil.modelData === Batterie.peripheriques[0] }
                            }
                        }
                    }

                    // sous-menu Batterie / Profil d'énergie
                    Rectangle {
                        Layout.row: racine.rang("batterie") * 3 + 1
                        Layout.fillWidth: true
                        visible: racine.montre("batterie") && (racine.sousMenu === "batterie" && racine.aBatterie)
                        implicitHeight: colBat.implicitHeight + 20
                        radius: Theme.rayonMoyen
                        color: Theme.surfaceContainer
                        border.width: 1
                        border.color: Theme.outlineVariant

                        ColumnLayout {
                            id: colBat
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            Text {
                                text: "Profil d'alimentation"
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: {
                                        const opts = [
                                            { "id": PowerProfile.PowerSaver, "nom": "Économie", "icone": "eco" },
                                            { "id": PowerProfile.Balanced, "nom": "Équilibré", "icone": "balance" }
                                        ];
                                        if (PowerProfiles.hasPerformanceProfile)
                                            opts.push({ "id": PowerProfile.Performance, "nom": "Perf.", "icone": "bolt" });
                                        return opts;
                                    }

                                    Rectangle {
                                        required property var modelData
                                        readonly property bool choisi: PowerProfiles.profile === modelData.id

                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        implicitHeight: 38
                                        radius: Theme.rayonPetit
                                        color: choisi ? Theme.primaryContainer : (maProf.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 4

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                textFormat: Text.PlainText
                                                text: modelData.icone
                                                color: choisi ? Theme.surPrimaryContainer : Theme.texteSecondaire
                                                font.family: Theme.policeIcones
                                                font.pixelSize: Theme.px(16)
                                            }
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                textFormat: Text.PlainText
                                                text: modelData.nom
                                                color: choisi ? Theme.surPrimaryContainer : Theme.texte
                                                font.family: Theme.policeTexte
                                                font.pixelSize: Theme.px(11)
                                                font.weight: choisi ? Font.Medium : Font.Normal
                                                renderType: Text.NativeRendering
                                            }
                                        }

                                        MouseArea {
                                            id: maProf
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: PowerProfiles.profile = modelData.id
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: Batterie.puissance > 0.1
                                textFormat: Text.PlainText
                                text: (Batterie.enCharge ? "Charge : " : "Consommation : ") + racine.watts(Batterie.puissance)
                                    + (racine.batterie?.energyCapacity > 0 ? " · " + racine.batterie.energy.toFixed(0) + "/" + racine.batterie.energyCapacity.toFixed(0) + " Wh" : "")
                                color: Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                renderType: Text.NativeRendering
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 30
                                radius: Theme.rayonPetit
                                color: maParamBat.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8

                                    Text { text: "settings"; color: Theme.primary; font.family: Theme.policeIcones; font.pixelSize: Theme.px(16) }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Gestion de l'énergie…"
                                        color: Theme.primary
                                        font.family: Theme.policeTexte
                                        font.pixelSize: Theme.px(12)
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                }

                                MouseArea {
                                    id: maParamBat
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: racine.ouvrirKcm("kcm_powerdevilprofilesconfig")
                                }
                            }
                        }
                    }

                    // --- PERSONNALISER + PARAMÈTRES SYSTÈME ---
                    RowLayout {
                        Layout.row: racine.rang("liens") * 3
                        visible: racine.montre("liens")
                        Layout.fillWidth: true
                        opacity: racine.etape(racine.rang("liens"))
                        transform: Translate { y: (1 - racine.etape(racine.rang("liens"))) * 14 }
                        spacing: Theme.espaceMoyen

                        BoutonLarge {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: "palette"
                            bulle: "personnaliser"
                            etiquette: "Personnaliser"
                            onClique: Etat.ouvrirPersonnaliser()
                        }

                        BoutonLarge {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: "settings"
                            bulle: "parametres"
                            etiquette: "Paramètres"
                            onClique: {
                                Etat.fermer();
                                Etat.lancerAppli(["systemsettings"]);
                            }
                        }
                    }

                    // --- PRESSE-PAPIERS + CAPTURE + TERMINAL (icônes seules pour rentrer dans la largeur) ---
                    RowLayout {
                        Layout.row: racine.rang("liens") * 3 + 1
                        visible: racine.montre("liens")
                        Layout.fillWidth: true
                        opacity: racine.etape(racine.rang("liens"))
                        transform: Translate { y: (1 - racine.etape(racine.rang("liens"))) * 14 }
                        spacing: Theme.espaceMoyen

                        BoutonLarge {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: "content_paste"
                            bulle: "pressepapiers"
                            etiquette: ""
                            onClique: Etat.basculer("pressepapiers")
                        }

                        BoutonLarge {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: "screenshot_region"
                            bulle: "capture"
                            etiquette: ""
                            onClique: Etat.basculer("capture")
                        }

                        BoutonLarge {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icone: "terminal"
                            bulle: "terminal"
                            etiquette: ""
                            onClique: {
                                Etat.fermer();
                                Etat.lancerAppli(["basti-term"]);
                            }
                        }
                    }

                    // --- ALIMENTATION ---
                    ColumnLayout {
                        Layout.row: racine.rang("alimentation") * 3
                        visible: racine.montre("alimentation")
                        Layout.fillWidth: true
                        opacity: racine.etape(racine.rang("alimentation"))
                        transform: Translate { y: (1 - racine.etape(racine.rang("alimentation"))) * 14 }
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: {
                                if (btnLock.survole) return btnLock.etiquette;
                                if (btnLogout.survole) return btnLogout.etiquette;
                                if (btnSuspend.survole) return btnSuspend.etiquette;
                                if (btnReboot.survole) return btnReboot.etiquette;
                                if (btnPoweroff.survole) return btnPoweroff.etiquette;
                                return "";
                            }
                            // place gardée même vide : apparaître pousserait les boutons hors de la souris
                            Layout.preferredHeight: Theme.px(16)
                            color: Theme.texteSecondaire
                            font.family: Theme.policeTexte
                            font.pixelSize: Theme.px(11)
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }

                        RowLayout {
                            id: puissance

                            Layout.fillWidth: true
                            spacing: Theme.espaceMoyen

                            BoutonPuissance {
                                id: btnLock
                                bulle: "verrouiller"
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                icone: "lock"
                                etiquette: "Verrouiller l'écran"
                                onAction: racine.executer(["loginctl", "lock-session"])
                            }

                            BoutonPuissance {
                                id: btnLogout
                                bulle: "deconnexion"
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                icone: "logout"
                                etiquette: "Se déconnecter"
                                confirmation: true
                                onAction: racine.executer(racine.commandeDeconnexion)
                            }

                            BoutonPuissance {
                                id: btnSuspend
                                bulle: "veille"
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                icone: "bedtime"
                                etiquette: "Mettre en veille"
                                confirmation: true
                                onAction: racine.executer(["systemctl", "suspend"])
                            }

                            BoutonPuissance {
                                id: btnReboot
                                bulle: "redemarrer"
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                icone: "restart_alt"
                                etiquette: "Redémarrer"
                                confirmation: true
                                onAction: racine.executer(["systemctl", "reboot"])
                            }

                            BoutonPuissance {
                                id: btnPoweroff
                                bulle: "eteindre"
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                icone: "power_settings_new"
                                etiquette: "Éteindre"
                                confirmation: true
                                onAction: racine.executer(["systemctl", "poweroff"])
                            }
                        }
                    }
                }
            }
        }
    }
}
