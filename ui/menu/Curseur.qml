import QtQuick
import QtQuick.Shapes

// Pointeur de souris des démos : flèche blanche bordée de noir ; clic() fait un petit appui et une onde.
Item {
    id: c

    property real taille: 22
    width: taille
    height: taille * 1.5
    z: 1000

    function clic() {
        appui.restart();
    }

    Behavior on x { enabled: c.glisse; NumberAnimation { duration: c.duree; easing.type: Easing.InOutCubic } }
    Behavior on y { enabled: c.glisse; NumberAnimation { duration: c.duree; easing.type: Easing.InOutCubic } }
    property bool glisse: true
    property int duree: 650

    Rectangle {
        id: onde
        x: -width / 2; y: -height / 2
        width: c.taille * 2.2 * echelle; height: width; radius: width / 2
        property real echelle: 0
        color: "transparent"
        border.color: "white"
        border.width: 2
        opacity: 1 - echelle
    }

    Shape {
        id: fleche
        width: c.taille; height: c.taille * 1.5
        preferredRendererType: Shape.CurveRenderer
        transformOrigin: Item.TopLeft
        ShapePath {
            strokeColor: "black"
            strokeWidth: 1.4
            fillColor: "white"
            joinStyle: ShapePath.RoundJoin
            readonly property real t: c.taille
            startX: 0; startY: 0
            PathLine { x: 0; y: 1.08 * c.taille }
            PathLine { x: 0.29 * c.taille; y: 0.82 * c.taille }
            PathLine { x: 0.5 * c.taille; y: 1.28 * c.taille }
            PathLine { x: 0.66 * c.taille; y: 1.21 * c.taille }
            PathLine { x: 0.46 * c.taille; y: 0.77 * c.taille }
            PathLine { x: 0.83 * c.taille; y: 0.77 * c.taille }
            PathLine { x: 0; y: 0 }
        }
    }

    SequentialAnimation {
        id: appui
        PropertyAction { target: onde; property: "echelle"; value: 0 }
        ParallelAnimation {
            NumberAnimation { target: fleche; property: "scale"; to: 0.82; duration: 90 }
            NumberAnimation { target: onde; property: "echelle"; to: 1; duration: 420; easing.type: Easing.OutCubic }
            SequentialAnimation {
                PauseAnimation { duration: 90 }
                NumberAnimation { target: fleche; property: "scale"; to: 1; duration: 140; easing.type: Easing.OutBack }
            }
        }
    }
}
