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
    // Hardware summary for Settings → About (loaded on demand).
    property string cpu: ""
    property string memory: ""
    property string storage: ""
    property string gpu: ""
    function gib(bytes) { return (bytes / 1073741824).toFixed(bytes > 10 * 1073741824 ? 0 : 1) + " GB"; }
    function refreshHardware() { hwProc.running = true; }
    Process {
        id: hwProc
        command: ["sh", "-c", "grep -m1 'model name' /proc/cpuinfo | cut -d: -f2; echo \"cores=$(nproc)\"; awk '/MemTotal/ {print \"mem=\" $2 * 1024}' /proc/meminfo; df -B1 --output=size,avail /var | tail -1 | awk '{print \"disk=\" $1 \" \" $2}'; for d in /sys/class/drm/card*/device; do [ -r \"$d/vendor\" ] && echo \"gpu=$(cat $d/vendor)\" && break; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                let cores = "", cpuName = "";
                for (const raw of lines) {
                    const l = raw.trim();
                    if (l.startsWith("cores=")) cores = l.slice(6);
                    else if (l.startsWith("mem=")) root.memory = root.gib(Number(l.slice(4)));
                    else if (l.startsWith("disk=")) { const [size, avail] = l.slice(5).split(" ").map(Number); root.storage = root.gib(avail) + " free of " + root.gib(size); }
                    else if (l.startsWith("gpu=")) { const v = l.slice(4); root.gpu = { "0x8086": "Intel", "0x1002": "AMD", "0x10de": "NVIDIA", "0x15ad": "VMware SVGA (virtual)", "0x80ee": "VirtualBox (virtual)", "0x1af4": "Virtio GPU (virtual)", "0x1234": "QEMU (virtual)", "0x1414": "Hyper-V (virtual)" }[v] || ""; }
                    else if (l && !cpuName) cpuName = l.replace(/\s+/g, " ").replace(/\(R\)|\(TM\)|CPU /g, "").trim();
                }
                root.cpu = cpuName + (cores && cpuName ? " · " + cores + " threads" : "");
            }
        }
    }
    Process {
        running: true
        command: ["uname", "-r"]
        stdout: StdioCollector { onStreamFinished: root.kernel = text.trim() }
    }
}
