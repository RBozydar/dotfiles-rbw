import QtQuick
import Quickshell
import Quickshell.Hyprland._Ipc
import Quickshell.Io
import "keyboard-layout-model.js" as KeyboardLayoutModel

Scope {
    id: root

    property var state: ({
            available: false,
            label: "--",
            name: "",
            nextIndex: 0
        })
    property string preferredKeyboard: ""
    property string errorMessage: ""
    readonly property string label: state.label
    readonly property bool available: state.available && errorMessage.length === 0

    function refresh(): void {
        refreshTimer.restart();
    }

    function next(): void {
        if (!available) {
            refresh();
            return;
        }
        if (switchProcess.running)
            return;
        switchProcess.command = ["hyprctl", "switchxkblayout", "all", String(state.nextIndex)];
        switchProcess.running = true;
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 3000
        running: root.errorMessage.length > 0
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        id: refreshTimer
        interval: 50
        onTriggered: {
            if (snapshotProcess.running)
                restart();
            else
                snapshotProcess.running = true;
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                root.preferredKeyboard = event.parse(2)[0];
                root.refresh();
            } else if (event.name === "configreloaded") {
                root.refresh();
            }
        }
    }

    Process {
        id: snapshotProcess
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.state = KeyboardLayoutModel.fromDevices(JSON.parse(text), root.preferredKeyboard);
                    root.errorMessage = "";
                } catch (error) {
                    root.errorMessage = "Cannot read keyboard layout: " + error;
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.errorMessage = "Keyboard layout query failed";
        }
    }

    Process {
        id: switchProcess
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.errorMessage = "Keyboard layout switch failed";
            root.refresh();
        }
    }

    IpcHandler {
        target: "keyboardLayout"
        function next(): void {
            root.next();
        }
        function status(): string {
            return JSON.stringify({
                label: root.label,
                available: root.available,
                name: root.state.name,
                error: root.errorMessage
            });
        }
    }
}
