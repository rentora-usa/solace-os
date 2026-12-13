import QtQuick
import QtQuick.Shapes
import qs.services

// The Solace mark, drawn live in the current accents: a sun meeting the horizon.
// Geometry matches branding/logo.svg (256-unit grid).
Item {
    id: root
    property real size: 16
    property color from: Theme.accent
    property color to: Theme.accent2
    readonly property real k: size / 256
    implicitWidth: size
    implicitHeight: size

    // arc
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 22 * root.k
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            strokeColor: Theme.mix(root.from, root.to, 0.25)
            startX: 48 * root.k; startY: 150 * root.k
            PathArc { x: 208 * root.k; y: 150 * root.k; radiusX: 80 * root.k; radiusY: 80 * root.k }
        }
    }
    // sun
    Rectangle {
        x: (128 - 34) * root.k; y: (150 - 34) * root.k
        width: 68 * root.k; height: width; radius: width / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: root.from }
            GradientStop { position: 1; color: Theme.mix(root.from, root.to, 0.6) }
        }
    }
    // horizon
    Rectangle {
        x: 28 * root.k; y: 176 * root.k
        width: 200 * root.k; height: 16 * root.k; radius: height / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: root.from }
            GradientStop { position: 1; color: root.to }
        }
    }
    Rectangle {
        x: 72 * root.k; y: 206 * root.k
        width: 112 * root.k; height: 12 * root.k; radius: height / 2
        opacity: 0.45
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: root.from }
            GradientStop { position: 1; color: root.to }
        }
    }
}
