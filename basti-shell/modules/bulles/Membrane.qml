import QtQuick
import qs.services

// La peau souple d'une bulle : le mouvement l'allonge, un choc la fait trembler, le survol la fait respirer.
// Deux ressorts peu amortis ; au repos plus rien ne se calcule ni ne se redessine.
ShaderEffect {
    id: racine

    property real rayon: 50
    property real debord: 10            // place laissée autour du disque pour ses déformations (px)
    property real vitesseX: 0           // px/s
    property real vitesseY: 0
    property bool survol: false

    property color fond: Qt.alpha(Theme.surfaceContainer, 0.80)
    property color haut: Theme.tertiary
    property color teinte: Theme.primary
    property color lisere: Qt.alpha(Qt.tint(teinte, Qt.alpha("white", 0.3)), survol ? 1 : 0.7)
    property color clair: Theme.texte
    property real part: -1
    property real reglable: 0
    property real reflet: 1

    // état des ressorts : allongement (x, y) et ride (z), avec leurs vitesses
    property real ax: 0
    property real ay: 0
    property real ride: 0
    property real dax: 0
    property real day: 0
    property real dride: 0
    property real phase: 0
    property real temps: 0
    property bool agitee: false

    // la déformation ne sort jamais de la marge
    readonly property real retenue: Math.min(1, (debord - 2) / Math.max(1, rayon * (Math.hypot(ax, ay) + Math.abs(ride))))
    readonly property vector4d onde: Qt.vector4d(ax * retenue, ay * retenue, ride * retenue, phase)
    readonly property vector2d taille: Qt.vector2d(width, height)

    width: 2 * (rayon + debord)
    height: width
    fragmentShader: Qt.resolvedUrl("../../shaders/membrane.frag.qsb")

    function secouer(force) {
        if (!Theme.bullesSouples)
            return;
        dride += force * 0.9;
        dax += force * 0.8;
        agitee = true;
    }

    function reposer() {
        ax = ay = ride = dax = day = dride = 0;
        agitee = false;
    }

    function avancer(dt) {
        temps += dt;
        phase += dt * 2.2;
        const allure = Math.hypot(vitesseX, vitesseY);
        const etire = Math.min(0.085, allure / 7000);
        const sens = 2 * Math.atan2(vitesseY, vitesseX);
        let cx = allure > 1 ? etire * Math.cos(sens) : 0, cy = allure > 1 ? etire * Math.sin(sens) : 0;
        if (survol) {
            cx += 0.016 * Math.cos(temps * 1.7);
            cy += 0.016 * Math.sin(temps * 1.7);
        }
        // par petits pas : le ressort reste stable quand une image tarde
        const pas = Math.ceil(dt / 0.008), h = dt / pas;
        for (let i = 0; i < pas; i++) {
            dax += (190 * (cx - ax) - 6 * dax) * h;
            day += (190 * (cy - ay) - 6 * day) * h;
            dride += (-330 * ride - 5 * dride) * h;
            ax += dax * h;
            ay += day * h;
            ride += dride * h;
        }
        if (!survol && allure < 5 && Math.abs(ax) + Math.abs(ay) + Math.abs(ride) < 0.002
                && Math.abs(dax) + Math.abs(day) + Math.abs(dride) < 0.03)
            reposer();
    }

    function reveiller() {
        if (Theme.bullesSouples)
            agitee = true;
    }
    onVitesseXChanged: reveiller()
    onVitesseYChanged: reveiller()
    onSurvolChanged: reveiller()
    Connections {
        target: Theme
        function onBullesSouplesChanged() {
            if (!Theme.bullesSouples)
                racine.reposer();
        }
    }

    FrameAnimation {
        running: racine.agitee && racine.visible
        onTriggered: racine.avancer(Math.min(0.05, Math.max(0.001, frameTime)))
    }
}
