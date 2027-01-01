import "./fx-rates-model.js" as FxRatesModel
import Quickshell
import Quickshell.Io
import QtQml

Scope {
    id: root

    property bool enabled: true
    property bool autoRefresh: true
    property int refreshIntervalMs: 3 * 60 * 60 * 1000
    property int resultLimit: 4
    property string cachePathOverride: ""
    property var ratesDocumentOverride: null
    property var ratesDocument: null
    property bool refreshing: false
    property bool available: false
    property bool ready: false
    property bool degraded: false
    property string reasonCode: "initializing"
    property string lastUpdatedAt: ""
    property string lastError: ""

    readonly property string cachePath: {
        if (cachePathOverride && cachePathOverride.length > 0)
            return cachePathOverride;

        const cacheHome = Quickshell.env("XDG_CACHE_HOME");
        const home = Quickshell.env("HOME");
        const resolvedCacheHome = cacheHome && cacheHome.length > 0 ? cacheHome : home + "/.cache";
        return resolvedCacheHome + "/rbw-shell.launcher-fx-rates.json";
    }
    readonly property var effectiveRatesDocument: {
        if (ratesDocumentOverride !== null && ratesDocumentOverride !== undefined)
            return FxRatesModel.normalizeRatesDocument(ratesDocumentOverride);
        return FxRatesModel.normalizeRatesDocument(ratesDocument);
    }

    function nowIsoString(): string {
        return new Date().toISOString();
    }

    function rateCount(document): int {
        const source = document && document.rates && typeof document.rates === "object" && !Array.isArray(document.rates) ? document.rates : {};
        return Object.keys(source).length;
    }

    function classifyFailureReason(message, fallbackCode): string {
        const normalized = String(message || "").toLowerCase();
        if (!normalized)
            return String(fallbackCode || "refresh_failed");
        if (normalized.indexOf("not found") >= 0 || normalized.indexOf("no such file") >= 0)
            return "dependency_missing";
        if (normalized.indexOf("permission denied") >= 0)
            return "permission_denied";
        if (normalized.indexOf("timed out") >= 0 || normalized.indexOf("timeout") >= 0)
            return "timeout";
        return String(fallbackCode || "refresh_failed");
    }

    function setDisabledState(): void {
        root.refreshing = false;
        root.available = false;
        root.ready = false;
        root.degraded = false;
        root.reasonCode = "integration_disabled";
        root.lastUpdatedAt = nowIsoString();
        root.lastError = "";
    }

    function applyDocument(document, reason): bool {
        const normalized = FxRatesModel.normalizeRatesDocument(document);
        if (!normalized)
            return false;

        root.ratesDocument = normalized;
        root.available = true;
        root.ready = true;
        root.degraded = false;
        root.reasonCode = String(reason || "ok");
        root.lastUpdatedAt = nowIsoString();
        root.lastError = "";
        return true;
    }

    function applyFailure(code, reason): void {
        const hasFallbackDocument = FxRatesModel.normalizeRatesDocument(root.ratesDocument) !== null;
        root.refreshing = false;
        root.degraded = true;
        root.reasonCode = String(code || "refresh_failed");
        root.lastUpdatedAt = nowIsoString();
        root.lastError = String(reason || "FX rates refresh failed");
        if (hasFallbackDocument) {
            root.available = true;
            root.ready = true;
            return;
        }

        root.available = false;
        root.ready = false;
    }

    function loadCachedDocument(): void {
        const parsed = FxRatesModel.parseRatesDocumentJson(String(ratesCacheFile.text() || ""));
        if (parsed) {
            applyDocument(parsed, "ok");
            return;
        }

        root.available = false;
        root.ready = false;
        root.degraded = false;
        root.reasonCode = "initializing";
        root.lastUpdatedAt = "";
        root.lastError = "";
    }

    function refresh(): void {
        if (!root.enabled) {
            root.setDisabledState();
            return;
        }
        if (ratesDocumentOverride !== null && ratesDocumentOverride !== undefined)
            return;
        if (ratesRefresh.running)
            return;

        root.refreshing = true;
        ratesRefresh.running = true;
    }

    function search(command): var {
        if (!enabled)
            return [];
        if (!ready)
            return [];

        const payload = command && command.payload ? command.payload : {};
        const query = payload.query === undefined ? "" : String(payload.query);
        return FxRatesModel.searchFxSnapshot(root.effectiveRatesDocument, query, root.resultLimit);
    }

    function describe(): var {
        const document = root.effectiveRatesDocument;
        return {
            kind: "adapter.search.fx_rates",
            integrationId: "launcher.fx",
            dependencyClass: "network_service",
            dataSensitivity: "none",
            effectType: "clipboard_copy",
            latencyExpectation: "background",
            cachePath: root.cachePath,
            enabled: root.enabled,
            available: root.available,
            ready: root.ready,
            degraded: root.degraded,
            reasonCode: root.reasonCode,
            lastUpdatedAt: root.lastUpdatedAt,
            refreshing: root.refreshing,
            autoRefresh: root.autoRefresh,
            provider: document ? String(document.provider || "ecb") : "ecb",
            base: document ? String(document.base || "EUR") : "EUR",
            referenceDate: document ? String(document.referenceDate || "") : "",
            rateCount: rateCount(document),
            lastError: root.lastError
        };
    }

    onEnabledChanged: {
        if (!enabled) {
            setDisabledState();
            return;
        }

        if (ratesDocumentOverride !== null && ratesDocumentOverride !== undefined) {
            if (!applyDocument(ratesDocumentOverride, "ok"))
                applyFailure("document_invalid", "FX rates override is invalid");
            return;
        }

        loadCachedDocument();
        refresh();
    }

    onRatesDocumentOverrideChanged: {
        if (!enabled)
            return;

        if (ratesDocumentOverride !== null && ratesDocumentOverride !== undefined) {
            if (!applyDocument(ratesDocumentOverride, "ok"))
                applyFailure("document_invalid", "FX rates override is invalid");
            return;
        }

        loadCachedDocument();
        refresh();
    }

    Component.onCompleted: {
        if (!enabled) {
            setDisabledState();
            return;
        }

        if (ratesDocumentOverride !== null && ratesDocumentOverride !== undefined) {
            if (!applyDocument(ratesDocumentOverride, "ok"))
                applyFailure("document_invalid", "FX rates override is invalid");
            return;
        }

        loadCachedDocument();
        refresh();
    }

    Timer {
        interval: root.refreshIntervalMs
        running: root.autoRefresh && root.enabled
        repeat: true
        onTriggered: root.refresh()
    }

    FileView {
        id: ratesCacheFile
        path: root.cachePath
        blockWrites: false
        watchChanges: true
        atomicWrites: true

        onTextChanged: {
            if (!root.enabled)
                return;
            if (root.ratesDocumentOverride !== null && root.ratesDocumentOverride !== undefined)
                return;

            const parsed = FxRatesModel.parseRatesDocumentJson(String(ratesCacheFile.text() || ""));
            if (!parsed)
                return;

            root.applyDocument(parsed, "ok");
        }
    }

    Process {
        id: ratesRefresh

        command: ["python3", Quickshell.shellPath("scripts/fetch-fx-rates-ecb.py")]
        workingDirectory: Quickshell.shellDir

        stdout: StdioCollector {
            id: ratesOutput
        }

        stderr: StdioCollector {
            id: ratesErrors
        }

        // qmllint disable signal-handler-parameters
        onExited: {
            root.refreshing = false;
            if (!root.enabled || root.ratesDocumentOverride != null)
                return;

            const stdoutText = String(ratesOutput.text ?? "");
            const stderrText = String(ratesErrors.text ?? "").trim();

            if (stdoutText.trim().length > 0) {
                const parsed = FxRatesModel.parseRatesDocumentJson(stdoutText);
                if (parsed) {
                    root.applyDocument(parsed, "ok");
                    ratesCacheFile.setText(JSON.stringify(parsed, null, 2) + "\n");
                    ratesCacheFile.waitForJob();
                    return;
                }
            }

            if (stderrText.length > 0)
                root.applyFailure(root.classifyFailureReason(stderrText, "refresh_failed"), stderrText);
            else if (stdoutText.trim().length > 0)
                root.applyFailure("document_invalid", "FX rates refresh returned invalid payload");
            else
                root.applyFailure("refresh_failed", "FX rates refresh returned no data");
        }
        // qmllint enable signal-handler-parameters
    }
}
