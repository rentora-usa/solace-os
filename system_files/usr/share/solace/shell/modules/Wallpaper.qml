import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The Solace "Aurora" wallpaper: a sunrise over a curved horizon in the site's
// amber and teal. It's artwork (branding/wallpaper-*.svg), rendered at build
// time to PNGs at common resolutions, so it stays crisp and band-free. The day
// and night versions cross-fade as the desktop phase changes.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "solace-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.bg

    // Pick the smallest rendering that covers the screen in physical pixels.
    readonly property real physW: width * (modelData?.devicePixelRatio ?? 1)
    readonly property string res: physW > 2560 ? "3840x2160" : physW > 1920 ? "2560x1440" : "1920x1080"
    readonly property string dir: "file:///usr/share/solace/wallpapers/"

    Image {
        anchors.fill: parent
        source: win.dir + "night-" + win.res + ".png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        mipmap: true
    }
    Image {
        anchors.fill: parent
        source: win.dir + "day-" + win.res + ".png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        mipmap: true
        opacity: Theme.day
        visible: opacity > 0.001
    }
    // A picture of your own from Settings → Appearance, over the Aurora artwork.
    Image {
        anchors.fill: parent
        readonly property string pick: Settings.opts.wallpaper || "aurora"
        visible: pick !== "aurora" && status === Image.Ready
        source: pick !== "aurora" ? "file://" + pick : ""
        sourceSize.width: win.physW
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
    }
}
