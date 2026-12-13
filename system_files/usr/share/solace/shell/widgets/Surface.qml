import QtQuick
import QtQuick.Effects
import qs.services

// Solace's base card: elevated fill, 1px hairline border, soft long shadow.
Rectangle {
    id: root
    property bool shadow: true
    property int level: 1   // 1 = elev, 2 = elev2

    color: level === 2 ? Theme.elev2 : Theme.elev
    radius: Theme.rMd
    border.width: 1
    border.color: Theme.border

    layer.enabled: shadow
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Theme.shadow
        shadowBlur: 1.0
        shadowVerticalOffset: 14
        shadowHorizontalOffset: 0
        blurMax: 48
        autoPaddingEnabled: true
    }
}
