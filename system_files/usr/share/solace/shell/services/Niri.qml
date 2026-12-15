pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Live view of the niri compositor: workspaces, windows, focus.
// Uses niri's JSON event stream, so it updates instantly with no polling.
Singleton {
    id: root

    property var workspaces: []   // sorted by output then idx
    property var windows: []
    property var focusedWindowId: null
    property var mru: []          // window ids, most recently focused first
    onFocusedWindowIdChanged: if (focusedWindowId !== null) mru = [focusedWindowId, ...mru.filter(i => i !== focusedWindowId)]
    // Windows in most-recently-used order (for Alt+Tab).
    readonly property var windowsByRecency: {
        const rank = id => { const i = mru.indexOf(id); return i < 0 ? 1e6 : i; };
        return windows.slice().sort((a, b) => rank(a.id) - rank(b.id));
    }

    readonly property var focusedWorkspace: workspaces.find(w => w.is_focused) ?? null
    readonly property string focusedOutput: focusedWorkspace?.output ?? ""
    readonly property var focusedWindow: windows.find(w => w.id === focusedWindowId) ?? null

    function workspacesOn(output) {
        return workspaces.filter(w => w.output === output);
    }
    function windowsOnWorkspace(id) {
        return windows.filter(w => w.workspace_id === id);
    }
    function focusedScreen() {
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++)
            if (screens[i].name === focusedOutput) return screens[i];
        return screens.length > 0 ? screens[0] : null;
    }

    function action(...args) { Quickshell.execDetached(["niri", "msg", "action", ...args.map(String)]); }
    function focusWorkspace(idx) { action("focus-workspace", idx); }
    function focusWindow(id) { action("focus-window", "--id", id); }
    function closeWindow(id) { action("close-window", "--id", id); }
    function quit() { action("quit", "--skip-confirmation"); }

    function sortWs(list) {
        return list.slice().sort((a, b) => a.output === b.output ? a.idx - b.idx : (a.output < b.output ? -1 : 1));
    }

    function handle(ev) {
        if (ev.WorkspacesChanged) {
            workspaces = sortWs(ev.WorkspacesChanged.workspaces);
        } else if (ev.WorkspaceActivated) {
            const { id, focused } = ev.WorkspaceActivated;
            const target = workspaces.find(w => w.id === id);
            if (!target) return;
            workspaces = workspaces.map(w => {
                const c = Object.assign({}, w);
                if (c.output === target.output) c.is_active = c.id === id;
                if (focused) c.is_focused = c.id === id;
                return c;
            });
        } else if (ev.WindowsChanged) {
            windows = ev.WindowsChanged.windows;
            const f = windows.find(w => w.is_focused);
            focusedWindowId = f ? f.id : null;
        } else if (ev.WindowOpenedOrChanged) {
            const win = ev.WindowOpenedOrChanged.window;
            const rest = windows.filter(w => w.id !== win.id);
            windows = [...rest, win];
            if (win.is_focused) focusedWindowId = win.id;
        } else if (ev.WindowClosed) {
            windows = windows.filter(w => w.id !== ev.WindowClosed.id);
            if (focusedWindowId === ev.WindowClosed.id) focusedWindowId = null;
        } else if (ev.WindowFocusChanged) {
            focusedWindowId = ev.WindowFocusChanged.id;
        }
    }

    Process {
        id: stream
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                try { root.handle(JSON.parse(line)); } catch (e) { console.warn("niri event:", e); }
            }
        }
        onExited: restart.start()
    }
    Timer { id: restart; interval: 1500; onTriggered: stream.running = true }
}
