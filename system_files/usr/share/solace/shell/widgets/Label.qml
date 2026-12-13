import QtQuick
import qs.services

// Text in Solace's type system. role: body | display | mono | eyebrow
Text {
    property string role: "body"
    property bool dim: false

    color: dim ? Theme.dim : Theme.text
    font.family: role === "display" ? Theme.fontDisplay : (role === "mono" || role === "eyebrow") ? Theme.fontMono : Theme.fontSans
    font.pixelSize: role === "eyebrow" ? 11 : 13
    font.weight: role === "display" ? Font.DemiBold : Font.Normal
    font.letterSpacing: role === "eyebrow" ? 1.2 : 0
    font.capitalization: role === "eyebrow" ? Font.AllUppercase : Font.MixedCase
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
