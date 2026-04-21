import QtQuick
import qs
import "../../../primitives" as BarPrimitives

Item {
    id: root

    required property var chromeBridge
    readonly property var codexUsageState: root.chromeBridge ? root.chromeBridge.codexUsageState : null
    readonly property real sessionRatio: root.clampRatio((root.codexUsageState ? Number(root.codexUsageState.fiveHourUsedPercent) : 0) / 100)
    readonly property real weeklyRatio: root.clampRatio((root.codexUsageState ? Number(root.codexUsageState.weeklyUsedPercent) : 0) / 100)
    readonly property color sessionAccent: root.codexUsageState && root.codexUsageState.fiveHourUsedPercent >= 90 ? Theme.error : (root.codexUsageState && root.codexUsageState.fiveHourUsedPercent >= 75 ? Theme.tertiary : Theme.primary)
    readonly property color weeklyAccent: root.codexUsageState && root.codexUsageState.weeklyUsedPercent >= 90 ? Theme.error : (root.codexUsageState && root.codexUsageState.weeklyUsedPercent >= 75 ? Theme.tertiary : Theme.secondary)
    implicitWidth: 360
    implicitHeight: codexColumn.implicitHeight

    function clampRatio(value): real {
        if (Number.isNaN(value))
            return 0;
        return Math.max(0, Math.min(1, value));
    }

    function formatPercent(value): string {
        if (value === null || value === undefined)
            return "--%";
        return `${Math.round(Number(value))}%`;
    }

    function formatReset(value): string {
        if (typeof value !== "string" || value.length === 0)
            return "--";

        const date = new Date(value);
        if (Number.isNaN(date.getTime()))
            return value;
        return Qt.formatDateTime(date, "ddd hh:mm");
    }

    Column {
        id: codexColumn

        width: root.implicitWidth
        spacing: 12

        Text {
            text: "Codex Usage"
            color: Theme.roleOnSurface
            font.family: Theme.fontSans
            font.pixelSize: 22
            font.weight: Font.DemiBold
        }

        Text {
            text: {
                if (!root.codexUsageState)
                    return "Unavailable";
                if (!root.codexUsageState.available)
                    return root.codexUsageState.errorMessage.length > 0 ? root.codexUsageState.errorMessage : "Unavailable";
                const plan = root.codexUsageState.accountPlan.length > 0 ? root.codexUsageState.accountPlan : "account";
                return `${plan}${root.codexUsageState.stale ? "  (stale)" : ""}`;
            }
            color: root.codexUsageState && root.codexUsageState.available ? Theme.roleOnSurfaceVariant : Theme.error
            font.family: Theme.fontSans
            font.pixelSize: 13
            wrapMode: Text.WordWrap
            width: parent.width
        }

        Column {
            width: parent.width
            spacing: 8

            Row {
                width: parent.width

                Text {
                    text: "Session (5h)"
                    color: Theme.roleOnSurfaceVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }

                Text {
                    anchors.right: parent.right
                    text: root.formatPercent(root.codexUsageState ? root.codexUsageState.fiveHourUsedPercent : null)
                    color: root.sessionAccent
                    font.family: Theme.fontMono
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
            }

            Rectangle {
                width: parent.width
                implicitHeight: 14
                radius: 7
                color: Theme.surfaceContainerLow
                border.width: 1
                border.color: Theme.outline

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * root.sessionRatio
                    radius: parent.radius
                    color: root.sessionAccent
                }
            }

            BarPrimitives.PopupMetricRow {
                width: parent.width
                label: "Resets"
                value: root.formatReset(root.codexUsageState ? root.codexUsageState.fiveHourResetsAt : "")
                valueColor: Theme.roleOnSurfaceVariant
            }
        }

        Column {
            width: parent.width
            spacing: 8

            Row {
                width: parent.width

                Text {
                    text: "Weekly"
                    color: Theme.roleOnSurfaceVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }

                Text {
                    anchors.right: parent.right
                    text: root.formatPercent(root.codexUsageState ? root.codexUsageState.weeklyUsedPercent : null)
                    color: root.weeklyAccent
                    font.family: Theme.fontMono
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
            }

            Rectangle {
                width: parent.width
                implicitHeight: 14
                radius: 7
                color: Theme.surfaceContainerLow
                border.width: 1
                border.color: Theme.outline

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * root.weeklyRatio
                    radius: parent.radius
                    color: root.weeklyAccent
                }
            }

            BarPrimitives.PopupMetricRow {
                width: parent.width
                label: "Resets"
                value: root.formatReset(root.codexUsageState ? root.codexUsageState.weeklyResetsAt : "")
                valueColor: Theme.roleOnSurfaceVariant
            }
        }

        BarPrimitives.PopupButton {
            text: "Refresh"
            accent: Theme.primary
            onClicked: root.codexUsageState?.refresh()
        }
    }
}
