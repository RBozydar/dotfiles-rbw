pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs

Item {
    id: root

    required property var screen

    property var menuHandle: null
    property var anchorItem: null
    property var menuStack: []
    property int anchorX: 0
    property int anchorY: 0
    property bool open: false
    property int menuWidth: 260
    property int maxMenuHeight: 520

    function show(handle, anchor, localX, localY): bool {
        if (!handle || !anchor)
            return false;

        root.menuHandle = handle;
        root.anchorItem = anchor;
        root.anchorX = Math.round(Number(localX) || 0);
        root.anchorY = Math.round(Number(localY) || 0);
        root.menuStack = [];
        root.open = true;
        return true;
    }

    function close(): void {
        root.open = false;
        root.menuHandle = null;
        root.anchorItem = null;
        root.menuStack = [];
    }

    function enterSubmenu(handle): void {
        if (!handle)
            return;

        root.menuStack = root.menuStack.concat([handle]);
    }

    function goBack(): void {
        const stack = root.menuStack.slice();
        if (stack.length === 0) {
            root.close();
            return;
        }

        stack.pop();
        root.menuStack = stack;
    }

    function resolvedIconSource(value): string {
        const rawIcon = String(value || "").trim();
        if (rawIcon.length === 0)
            return Quickshell.shellPath("assets/transparent-icon.svg");
        if (rawIcon.charAt(0) === "/" || rawIcon.indexOf("file:") === 0 || rawIcon.indexOf("qrc:") === 0 || rawIcon.indexOf("image:") === 0)
            return rawIcon;

        // DBusMenu often gives theme icon names that may not exist in the
        // current icon theme. Use a valid transparent image instead of letting
        // Qt render its broken-image placeholder.
        return Quickshell.shellPath("assets/transparent-icon.svg");
    }

    PanelWindow {
        id: menuWindow

        visible: root.open
        screen: root.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        mask: Region {
            item: closeSurface
        }

        readonly property var anchorPoint: root.anchorItem ? root.anchorItem.mapToItem(null, root.anchorX, root.anchorY) : Qt.point(width - root.menuWidth - Theme.barMargin, Theme.barOuterHeight)
        readonly property int desiredX: Math.round(anchorPoint.x - (root.menuWidth / 2))
        readonly property int desiredY: Math.round(anchorPoint.y + 8)
        readonly property int cardHeight: Math.min(root.maxMenuHeight, menuContent.implicitHeight + 16)
        readonly property int cardX: Math.max(Theme.barMargin, Math.min(width - root.menuWidth - Theme.barMargin, desiredX))
        readonly property int cardY: Math.max(Theme.barMargin, Math.min(height - cardHeight - Theme.barMargin, desiredY))

        Item {
            id: closeSurface

            anchors.fill: parent
            visible: root.open

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: root.close()
            }
        }

        Rectangle {
            id: menuCard

            visible: root.open
            x: menuWindow.cardX
            y: menuWindow.cardY
            width: root.menuWidth
            height: menuWindow.cardHeight
            radius: Theme.chipRadius
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Theme.outline
            clip: true

            // The root handle owns the entire DBusMenu tree, including submenus.
            QsMenuOpener {
                id: rootOpener

                menu: root.menuHandle
            }

            QsMenuOpener {
                id: submenuOpener

                menu: root.menuStack.length ? root.menuStack[root.menuStack.length - 1] : null
            }

            Flickable {
                anchors.fill: parent
                anchors.margins: 8
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                contentWidth: width
                contentHeight: menuContent.implicitHeight

                Column {
                    id: menuContent

                    width: parent.width
                    spacing: 2

                    Rectangle {
                        visible: root.menuStack.length > 0
                        width: parent.width
                        height: visible ? 34 : 0
                        radius: Theme.chipRadius
                        color: backMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "< Back"
                            color: Theme.roleOnSurface
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: backMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.goBack()
                        }
                    }

                    Repeater {
                        model: root.menuStack.length ? submenuOpener.children : rootOpener.children

                        delegate: Item {
                            id: menuEntry

                            required property var modelData

                            readonly property bool separator: !!modelData.isSeparator
                            readonly property bool disabled: modelData.enabled === false
                            readonly property bool highlighted: entryMouse.containsMouse && !separator && !disabled

                            width: menuContent.width
                            height: separator ? 12 : 34

                            Rectangle {
                                visible: menuEntry.separator
                                anchors.centerIn: parent
                                width: parent.width - 16
                                height: 1
                                color: Theme.outlineVariant
                            }

                            Rectangle {
                                visible: !menuEntry.separator
                                anchors.fill: parent
                                radius: Theme.chipRadius
                                color: menuEntry.highlighted ? Theme.surfaceContainerHigh : "transparent"
                            }

                            RowLayout {
                                visible: !menuEntry.separator
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10

                                Item {
                                    readonly property string iconSource: root.resolvedIconSource(menuEntry.modelData.icon)

                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18

                                    IconImage {
                                        anchors.centerIn: parent
                                        width: 16
                                        height: 16
                                        source: parent.iconSource
                                        visible: parent.iconSource.length > 0
                                    }
                                }

                                Text {
                                    text: String(menuEntry.modelData.text || "")
                                    color: menuEntry.disabled ? Theme.withAlpha(Theme.roleOnSurface, 0.45) : Theme.roleOnSurface
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    visible: menuEntry.modelData.hasChildren || (menuEntry.modelData.buttonType !== QsMenuButtonType.None && menuEntry.modelData.checkState !== Qt.Unchecked)
                                    text: menuEntry.modelData.hasChildren ? "›" : (menuEntry.modelData.checkState === Qt.PartiallyChecked ? "−" : "✓")
                                    color: Theme.roleOnSurfaceVariant
                                    font.family: Theme.fontSans
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                }
                            }

                            MouseArea {
                                id: entryMouse

                                anchors.fill: parent
                                enabled: !menuEntry.separator && !menuEntry.disabled
                                hoverEnabled: true
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (menuEntry.modelData.hasChildren) {
                                        root.enterSubmenu(menuEntry.modelData);
                                        return;
                                    }

                                    menuEntry.modelData.triggered();
                                    root.close();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
