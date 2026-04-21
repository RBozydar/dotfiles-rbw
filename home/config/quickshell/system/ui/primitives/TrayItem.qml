import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs

MouseArea {
    id: root

    required property SystemTrayItem item

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    implicitWidth: 18
    implicitHeight: 18

    function showMenu(): void {
        if (!root.item?.hasMenu)
            return;

        const window = root.QsWindow.window;
        if (!window)
            return;

        const localAnchorX = Math.round(root.width / 2);
        const localAnchorY = root.height + 8;
        const mapped = root.mapToItem(null, localAnchorX, localAnchorY);
        root.item.display(window, Math.round(mapped.x), Math.round(mapped.y));
    }

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton) {
            if (root.item.onlyMenu && root.item.hasMenu)
                root.showMenu();
            else
                root.item.activate();
        } else if (mouse.button === Qt.RightButton) {
            if (root.item.hasMenu)
                root.showMenu();
            else
                root.item.secondaryActivate();
        } else if (mouse.button === Qt.MiddleButton) {
            root.item.secondaryActivate();
        }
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
