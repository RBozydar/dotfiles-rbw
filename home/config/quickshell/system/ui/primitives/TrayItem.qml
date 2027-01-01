import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs

MouseArea {
    id: root

    required property SystemTrayItem item
    property var trayMenu: null
    property var trayInteropAdapter: null
    property var windowActivationAdapter: null

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    implicitWidth: 18
    implicitHeight: 18

    function itemText(value): string {
        if (typeof value !== "string")
            return "";
        return value.toLowerCase();
    }

    function preferVisibleMenuOnPrimaryClick(): bool {
        const id = root.itemText(root.item?.id);
        const title = root.itemText(root.item?.title);
        return id.indexOf("steam") >= 0 || title.indexOf("steam") >= 0;
    }

    function showMenu(): bool {
        if (!root.item?.hasMenu)
            return false;

        // qmllint disable unresolved-type
        const menuHandle = root.item.menu;
        // qmllint enable unresolved-type
        if (root.trayMenu && typeof root.trayMenu.show === "function" && root.trayMenu.show(menuHandle, root, Math.round(root.width / 2), root.height + 8))
            return true;

        const window = root.QsWindow.window;
        if (!window)
            return false;

        const localAnchorX = Math.round(root.width / 2);
        const localAnchorY = root.height + 8;
        const mapped = root.mapToItem(null, localAnchorX, localAnchorY);
        root.item.display(window, Math.round(mapped.x), Math.round(mapped.y));
        return true;
    }

    function invokeStatusNotifier(methodName, mouse): bool {
        if (!root.trayInteropAdapter || typeof root.trayInteropAdapter.invoke !== "function")
            return false;

        const globalPos = root.mapToGlobal(mouse.x, mouse.y);
        return root.trayInteropAdapter.invoke(root.item, methodName, Math.round(globalPos.x), Math.round(globalPos.y));
    }

    function focusOrLaunchPreferredWindow(): bool {
        if (!root.preferVisibleMenuOnPrimaryClick())
            return false;
        if (!root.windowActivationAdapter || typeof root.windowActivationAdapter.focusOrLaunchSteam !== "function")
            return false;

        return root.windowActivationAdapter.focusOrLaunchSteam();
    }

    function openContextMenu(mouse): bool {
        return root.showMenu() || root.invokeStatusNotifier("ContextMenu", mouse);
    }

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton) {
            if (root.item.onlyMenu && root.item.hasMenu) {
                if (!root.openContextMenu(mouse))
                    if (!root.invokeStatusNotifier("SecondaryActivate", mouse))
                        root.item.secondaryActivate();
            } else if (root.preferVisibleMenuOnPrimaryClick() && root.item.hasMenu) {
                root.focusOrLaunchPreferredWindow();
                root.invokeStatusNotifier("Activate", mouse);
                root.showMenu();
            } else if (root.preferVisibleMenuOnPrimaryClick()) {
                if (!root.invokeStatusNotifier("SecondaryActivate", mouse))
                    root.item.secondaryActivate();
            } else {
                if (!root.invokeStatusNotifier("Activate", mouse))
                    root.item.activate();
            }
        } else if (mouse.button === Qt.RightButton) {
            if (!root.openContextMenu(mouse))
                if (!root.invokeStatusNotifier("SecondaryActivate", mouse))
                    root.item.secondaryActivate();
        } else if (mouse.button === Qt.MiddleButton) {
            if (!root.invokeStatusNotifier("SecondaryActivate", mouse))
                root.item.secondaryActivate();
        }
    }

    onDoubleClicked: mouse => {
        if (mouse.button !== Qt.LeftButton)
            return;
        if (root.preferVisibleMenuOnPrimaryClick()) {
            if (!root.invokeStatusNotifier("SecondaryActivate", mouse))
                root.item.secondaryActivate();
        } else if (root.item.hasMenu)
            root.openContextMenu(mouse);
    }

    onWheel: wheel => {
        root.item.scroll(Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y) ? wheel.angleDelta.x : wheel.angleDelta.y, Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y));
        wheel.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        radius: 9
        color: root.containsMouse ? Theme.surfaceContainerHigh : "transparent"
    }

    IconImage {
        anchors.fill: parent
        anchors.margins: 1
        source: root.item.icon
    }
}
