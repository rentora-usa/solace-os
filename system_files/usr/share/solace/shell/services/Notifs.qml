pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// The desktop notification daemon. Popups show briefly, and the history stays in the control center.
Singleton {
    id: root

    readonly property var history: server.trackedNotifications.values
    readonly property int count: history.length
    property var popups: []

    function dismissPopup(n) { popups = popups.filter(p => p !== n); }
    function clearAll() {
        const all = history.slice();
        for (const n of all) n.dismiss();
        popups = [];
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        imageSupported: true
        actionsSupported: true
        actionIconsSupported: true

        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => root.dismissPopup(n));
            const quiet = Settings.opts.doNotDisturb && n.urgency !== NotificationUrgency.Critical;
            if (!quiet) root.popups = [n, ...root.popups].slice(0, 4);
        }
    }
}
