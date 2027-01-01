pragma ComponentBehavior: Bound
import QtQml
import Quickshell.Io
import Quickshell.Services.SystemTray
import Quickshell

QtObject {
    id: root

    property bool startupReconcileEnabled: true
    property int startupReconcileAttempts: 5
    property int startupReconcileIntervalMs: 1200
    property int startupReconcileRemaining: 0

    function invoke(item, method, globalX, globalY): bool {
        const id = String(item?.id || "").trim();
        if (!id)
            return false;

        const request = invocation.createObject(root, {
            trayItem: item,
            action: method,
            command: ["sh", Quickshell.shellPath("scripts/tray-invoke.sh"), id, method, String(Math.round(globalX)), String(Math.round(globalY))]
        });
        if (!request)
            return false;
        return true;
    }

    readonly property Component invocation: Component {
        Process {
            required property SystemTrayItem trayItem
            required property string action
            running: true

            onExited: (exitCode, exitStatus) => {
                if (exitCode !== 0 && trayItem) {
                    if (action === "Activate")
                        trayItem.activate();
                    else
                        trayItem.secondaryActivate();
                }
                destroy();
            }
        }
    }

    function reconcileWatcherItems(): void {
        const script = ["command -v busctl >/dev/null 2>&1 || exit 0", "busctl --user list 2>/dev/null | awk '{print $1}' | grep '^org.kde.StatusNotifierItem-' | while IFS= read -r service; do", "  [ -z \"$service\" ] && continue", "  dbus-send --session --type=method_call --dest=org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.kde.StatusNotifierWatcher.RegisterStatusNotifierItem string:\"${service}/StatusNotifierItem\" >/dev/null 2>&1 || true", "done"].join("\n");

        Quickshell.execDetached({
            command: ["sh", "-lc", script],
            workingDirectory: Quickshell.shellDir
        });
    }

    function scheduleStartupReconcile(): void {
        if (!root.startupReconcileEnabled)
            return;
        root.startupReconcileRemaining = Math.max(0, Number(root.startupReconcileAttempts) || 0);
        if (root.startupReconcileRemaining <= 0)
            return;
        startupReconcileTimer.restart();
    }

    Component.onCompleted: scheduleStartupReconcile()

    property var startupReconcileTimer: Timer {
        interval: Math.max(250, Number(root.startupReconcileIntervalMs) || 1200)
        repeat: true
        running: false
        triggeredOnStart: true
        onTriggered: {
            root.reconcileWatcherItems();
            root.startupReconcileRemaining -= 1;
            if (root.startupReconcileRemaining <= 0)
                stop();
        }
    }
}
