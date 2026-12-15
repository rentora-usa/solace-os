import QtQuick
import QtQuick.Layouts
import qs.services

// Desktop widget: CPU (with a short history), memory and disk.
DeskCard {
    id: card
    implicitHeight: col.implicitHeight + 28
    Component.onCompleted: SysStats.users += 1
    Component.onDestruction: SysStats.users -= 1

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Icon { name: "memory"; size: 18; color: Theme.accent }
            Label { text: "Processor"; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Label { text: Math.round(SysStats.cpu * 100) + "%"; role: "mono" }
        }
        Canvas {
            id: spark
            Layout.fillWidth: true
            implicitHeight: 38
            readonly property var data: SysStats.cpuHistory
            onDataChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const n = 40, w = width, h = height;
                if (data.length < 2) return;
                const pts = data.map((v, i) => [w - (data.length - 1 - i) * w / (n - 1), h - 2 - v * (h - 4)]);
                ctx.beginPath();
                ctx.moveTo(pts[0][0], h);
                for (const p of pts) ctx.lineTo(p[0], p[1]);
                ctx.lineTo(w, h);
                ctx.closePath();
                const g = ctx.createLinearGradient(0, 0, 0, h);
                g.addColorStop(0, Theme.alpha(Theme.accent, 0.35));
                g.addColorStop(1, Theme.alpha(Theme.accent, 0));
                ctx.fillStyle = g;
                ctx.fill();
                ctx.beginPath();
                ctx.moveTo(pts[0][0], pts[0][1]);
                for (const p of pts) ctx.lineTo(p[0], p[1]);
                ctx.strokeStyle = Theme.accent;
                ctx.lineWidth = 1.6;
                ctx.stroke();
            }
        }
        Repeater {
            model: [
                { icon: "memory_alt", label: "Memory", value: SysStats.mem, text: SysStats.memUsedGb.toFixed(1) + " / " + SysStats.memTotalGb.toFixed(0) + " GB" },
                { icon: "hard_drive", label: "Disk", value: SysStats.disk, text: SysStats.diskFree }
            ]
            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 5
                RowLayout {
                    Layout.fillWidth: true
                    Icon { name: modelData.icon; size: 16; color: Theme.dim }
                    Label { text: modelData.label; font.pixelSize: 12 }
                    Item { Layout.fillWidth: true }
                    Label { text: modelData.text; dim: true; font.pixelSize: 11; role: "mono" }
                }
                ProgressLine { Layout.fillWidth: true; value: modelData.value }
            }
        }
    }
}
