pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool available: false
    property bool hasData: false
    property bool stale: false
    property string errorMessage: ""
    property string fetchedAt: ""
    property string workingDirectory: ""
    property string probeWorkingDirectory: "/home/rbw/repo"

    property real fiveHourUsedPercent: 0
    property real fiveHourRemainingPercent: 100
    property string fiveHourResetsAt: ""
    property real weeklyUsedPercent: 0
    property real weeklyRemainingPercent: 100
    property string weeklyResetsAt: ""

    property bool hasCredits: false
    property bool unlimitedCredits: false
    property var creditsRemaining: null

    property string accountPlan: ""
    property string accountEmail: ""
    property bool requiresOpenAIAuth: false

    function parsedPercent(value, fallback): real {
        if (value === null || value === undefined)
            return fallback;

        const numeric = Number(value);
        if (Number.isNaN(numeric))
            return fallback;

        return Math.max(0, Math.min(100, numeric));
    }

    function parsedString(value, fallback): string {
        if (typeof value !== "string")
            return fallback;
        return value;
    }

    function parsedNullableNumber(value, fallback) {
        if (value === null || value === undefined)
            return fallback;

        const numeric = Number(value);
        if (Number.isNaN(numeric))
            return fallback;
        return numeric;
    }

    function refresh(): void {
        if (!probe.running)
            probe.running = true;
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 180000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: probe

        command: [
            "python3",
            Quickshell.shellPath("scripts/codex_rpc_probe.py"),
            "--cwd",
            root.probeWorkingDirectory
        ]
        workingDirectory: Quickshell.shellDir

        stdout: SplitParser {
            onRead: data => {
                const line = data.trim();
                if (!line)
                    return;

                try {
                    const payload = JSON.parse(line);
                    root.fetchedAt = root.parsedString(payload.fetchedAt, root.fetchedAt);
                    root.workingDirectory = root.parsedString(payload.workingDirectory, root.workingDirectory);

                    if (payload.ok === true) {
                        const usage = payload.usage ?? {};
                        const fiveHour = usage.fiveHour ?? {};
                        const weekly = usage.weekly ?? {};
                        const credits = payload.credits ?? {};
                        const accountEnvelope = payload.account ?? {};
                        const account = accountEnvelope.account ?? {};

                        root.available = true;
                        root.hasData = true;
                        root.stale = false;
                        root.errorMessage = "";

                        root.fiveHourUsedPercent = root.parsedPercent(fiveHour.usedPercent, root.fiveHourUsedPercent);
                        root.fiveHourRemainingPercent = root.parsedPercent(fiveHour.remainingPercent, root.fiveHourRemainingPercent);
                        root.fiveHourResetsAt = root.parsedString(fiveHour.resetsAt, "");

                        root.weeklyUsedPercent = root.parsedPercent(weekly.usedPercent, root.weeklyUsedPercent);
                        root.weeklyRemainingPercent = root.parsedPercent(weekly.remainingPercent, root.weeklyRemainingPercent);
                        root.weeklyResetsAt = root.parsedString(weekly.resetsAt, "");

                        root.hasCredits = Boolean(credits.hasCredits ?? false);
                        root.unlimitedCredits = Boolean(credits.unlimited ?? false);
                        root.creditsRemaining = root.parsedNullableNumber(credits.remaining, null);

                        root.accountPlan = root.parsedString(account.plan, "");
                        root.accountEmail = root.parsedString(account.email, "");
                        root.requiresOpenAIAuth = Boolean(accountEnvelope.requiresOpenAIAuth ?? accountEnvelope.requiresOpenaiAuth ?? false);
                        return;
                    }

                    root.available = false;
                    root.stale = root.hasData;
                    root.errorMessage = root.parsedString(payload?.error?.message, "Codex usage unavailable");
                } catch (error) {
                    root.available = false;
                    root.stale = root.hasData;
                    root.errorMessage = "Codex usage parse error";
                    console.log(`codex-usage parse error: ${error}`);
                }
            }
        }
    }
}
