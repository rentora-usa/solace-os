import QtQuick
import qs.services

// A Material Symbols Rounded glyph. `name` is the symbol's ligature, e.g. "wifi".
Text {
    id: root
    property string name: ""
    property real fill: 0
    property int size: 18

    text: name
    color: Theme.text
    font.family: Theme.fontIcon
    font.pixelSize: size
    font.variableAxes: ({ "FILL": fill, "wght": 400, "opsz": Math.max(20, Math.min(48, size)) })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.QtRendering

    Behavior on fill { NumberAnimation { duration: Theme.motion(160) } }
}
