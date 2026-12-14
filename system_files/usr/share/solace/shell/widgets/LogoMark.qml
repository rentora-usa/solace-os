import QtQuick
import QtQuick.Shapes
import qs.services

// The Solace mark, drawn live in the current accent. Same geometry as the
// website's brand mark and branding/logo.svg (24-unit grid).
Item {
    id: root
    property real size: 16
    property color color: Theme.accent
    readonly property real k: size / 24
    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // hexagon
        ShapePath {
            strokeColor: root.color
            strokeWidth: 1.6 * root.k
            fillColor: "transparent"
            joinStyle: ShapePath.MiterJoin
            startX: 12 * root.k; startY: 2 * root.k
            PathLine { x: 21 * root.k; y: 7 * root.k }
            PathLine { x: 21 * root.k; y: 17 * root.k }
            PathLine { x: 12 * root.k; y: 22 * root.k }
            PathLine { x: 3 * root.k; y: 17 * root.k }
            PathLine { x: 3 * root.k; y: 7 * root.k }
            PathLine { x: 12 * root.k; y: 2 * root.k }
        }
        // the three diagonals, softer
        ShapePath {
            strokeColor: Theme.alpha(root.color, 0.45)
            strokeWidth: 1 * root.k
            fillColor: "transparent"
            startX: 12 * root.k; startY: 2 * root.k
            PathLine { x: 12 * root.k; y: 22 * root.k }
            PathMove { x: 3 * root.k; y: 7 * root.k }
            PathLine { x: 21 * root.k; y: 17 * root.k }
            PathMove { x: 21 * root.k; y: 7 * root.k }
            PathLine { x: 3 * root.k; y: 17 * root.k }
        }
    }
}
