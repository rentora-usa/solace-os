import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services

// Solace's living wallpaper. It is drawn, not an image: the site's amber and
// teal glows drift slowly over the phase colour, a warm horizon rises at dawn
// and dusk, and a light grain sits on top. It changes with the time of day.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "solace-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.bg

    component Glow: Shape {
        id: glow
        property real cx: 0
        property real cy: 0
        property real r: 400
        property color tint: "white"
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: glow.cx; centerY: glow.cy
                focalX: glow.cx; focalY: glow.cy
                centerRadius: glow.r
                GradientStop { position: 0.0; color: glow.tint }
                GradientStop { position: 0.55; color: Theme.alpha(glow.tint, glow.tint.a * 0.35) }
                GradientStop { position: 1.0; color: Theme.alpha(glow.tint, 0) }
            }
            startX: 0; startY: 0
            PathLine { x: glow.width; y: 0 }
            PathLine { x: glow.width; y: glow.height }
            PathLine { x: 0; y: glow.height }
            PathLine { x: 0; y: 0 }
        }
    }

    Item {
        id: scene
        anchors.fill: parent
        readonly property real span: Math.max(width, height)

        property real drift: 0
        NumberAnimation on drift {
            from: 0; to: Math.PI * 2
            duration: 120000
            loops: Animation.Infinite
            running: !Settings.opts.reduceMotion
        }

        // Base: a faint vertical shade so the screen never looks flat.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.mix(Theme.bg, Theme.elev2, 0.35) }
                GradientStop { position: 1; color: Theme.bg }
            }
        }

        // Amber: the primary accent, brighter by day.
        Glow {
            cx: scene.width * (0.22 + 0.035 * Math.sin(scene.drift))
            cy: scene.height * (0.30 + 0.04 * Math.cos(scene.drift * 0.8))
            r: scene.span * 0.55
            tint: Theme.alpha(Theme.accent, 0.16 + 0.10 * Theme.day)
        }
        // Teal: the secondary accent, stronger at night.
        Glow {
            cx: scene.width * (0.80 + 0.03 * Math.cos(scene.drift * 1.1))
            cy: scene.height * (0.58 + 0.04 * Math.sin(scene.drift * 0.9))
            r: scene.span * 0.48
            tint: Theme.alpha(Theme.accent2, 0.10 + 0.08 * (1 - Theme.day))
        }
        // Horizon: a warm band that rises at dawn and dusk (the "Aurora").
        Glow {
            cx: scene.width * 0.5
            cy: scene.height * 1.12
            r: scene.span * 0.62
            tint: Theme.alpha(Theme.mix(Theme.col("#e9765a"), Theme.col("#f3b562"), Theme.day), 0.34 * Theme.dusk + 0.05)
        }

        // Grain (the site's --grain-opacity)
        Image {
            id: grain
            anchors.fill: parent
            fillMode: Image.Tile
            opacity: Theme.grain
            smooth: false
        }
        Canvas {
            id: noise
            width: 160; height: 160
            visible: grain.source == ""
            opacity: 0.001 // must stay in the scene graph to paint once
            onPaint: {
                const ctx = getContext("2d");
                const img = ctx.createImageData(width, height);
                for (let i = 0; i < img.data.length; i += 4) {
                    const v = Math.random() * 255;
                    img.data[i] = v; img.data[i + 1] = v; img.data[i + 2] = v; img.data[i + 3] = 255;
                }
                ctx.putImageData(img, 0, 0);
            }
            onPainted: grain.source = toDataURL("image/png")
        }
    }
}
