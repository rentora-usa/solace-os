pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Static system identity from /usr/lib/os-release and the kernel.
Singleton {
    id: root
    property string version: "14.2"
    property string codename: "Aurora"
    property string build: ""
    property string fedora: ""
    property string kernel: ""

    FileView {
        path: "/usr/lib/os-release"
        onLoaded: {
            const kv = {};
            for (const line of text().split("\n")) {
                const m = line.match(/^([A-Z_]+)=("?)(.*)\2$/);
                if (m) kv[m[1]] = m[3];
            }
            const ver = (kv.VERSION || "").replace(/\s*\(.*\)/, "");
            if (ver) root.version = ver;
            if (kv.SOLACE_CODENAME) root.codename = kv.SOLACE_CODENAME;
            root.build = kv.SOLACE_BUILD || "";
            root.fedora = kv.VERSION_ID || "";
        }
    }
    Process {
        running: true
        command: ["uname", "-r"]
        stdout: StdioCollector { onStreamFinished: root.kernel = text.trim() }
    }
}
