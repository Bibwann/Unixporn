import QtQuick
import QtQuick.Shapes

// Logo du bouton Démarrer : quatre carreaux, dégradé bleu de Windows 11.
Shape {
    id: logo

    property real taille: 24
    readonly property real c: taille * 0.47   // côté d'un carreau
    readonly property real e: taille - 2 * c  // écart

    width: taille
    height: taille
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: 0
        strokeColor: "transparent"
        fillGradient: LinearGradient {
            x1: 0; y1: 0; x2: logo.taille; y2: logo.taille
            GradientStop { position: 0; color: "#61d1ff" }
            GradientStop { position: 1; color: "#0f6fd8" }
        }
        PathRectangle { x: 0; y: 0; width: logo.c; height: logo.c; radius: 1 }
        PathRectangle { x: logo.c + logo.e; y: 0; width: logo.c; height: logo.c; radius: 1 }
        PathRectangle { x: 0; y: logo.c + logo.e; width: logo.c; height: logo.c; radius: 1 }
        PathRectangle { x: logo.c + logo.e; y: logo.c + logo.e; width: logo.c; height: logo.c; radius: 1 }
    }
}
