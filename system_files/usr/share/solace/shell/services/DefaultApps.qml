pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Default applications, via xdg-mime (per user, no admin rights needed).
Singleton {
    id: root

    // kind → which MIME types it owns, and which desktop categories qualify an app.
    readonly property var kinds: [
        { id: "browser", label: "Web browser", icon: "language", category: "WebBrowser",
          mimes: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"] },
        { id: "files", label: "Files", icon: "folder", category: "FileManager", mimes: ["inode/directory"] },
        { id: "text", label: "Text editor", icon: "edit_note", category: "TextEditor", mimes: ["text/plain"] },
        { id: "images", label: "Image viewer", icon: "image", category: "Viewer",
          mimes: ["image/png", "image/jpeg", "image/webp", "image/gif", "image/svg+xml"] },
        { id: "archives", label: "Archives", icon: "folder_zip", category: "Archiving",
          mimes: ["application/zip", "application/x-tar", "application/gzip", "application/x-7z-compressed"] }
    ]
    property var current: ({})   // kind id → desktop id (without .desktop)

    function candidates(kind) {
        return DesktopEntries.applications.values
            .filter(e => !e.noDisplay && (e.categories || []).includes(kind.category))
            .map(e => ({ value: e.id, label: e.name }))
            .sort((a, b) => a.label.localeCompare(b.label));
    }

    function refresh() {
        for (const k of kinds) {
            const p = queryComp.createObject(root, { kind: k.id, command: ["xdg-mime", "query", "default", k.mimes[0]] });
            p.running = true;
        }
    }
    Component {
        id: queryComp
        Process {
            id: qp
            property string kind
            stdout: StdioCollector {
                onStreamFinished: {
                    const c = Object.assign({}, root.current);
                    c[qp.kind] = text.trim().replace(/\.desktop$/, "");
                    root.current = c;
                    qp.destroy();
                }
            }
        }
    }
    function set(kindId, appId) {
        const k = kinds.find(x => x.id === kindId);
        if (!k) return;
        Quickshell.execDetached(["xdg-mime", "default", appId + ".desktop", ...k.mimes]);
        const c = Object.assign({}, current);
        c[kindId] = appId;
        current = c;
    }
}
