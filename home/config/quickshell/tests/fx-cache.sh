#!/bin/sh
set -eu

root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp "$root/system/adapters/search/FxRatesAdapter.qml" "$root/system/adapters/search/fx-rates-model.js" "$tmp/"
echo '{"rates":{"USD":1.1},"base":"EUR"}' >"$tmp/rates.json"
cat >"$tmp/python3" <<'MOCK'
#!/bin/sh
sleep 0.1
echo offline >&2
exit 1
MOCK
chmod +x "$tmp/python3"
cat >"$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
ShellRoot {
    FxRatesAdapter {
        id: fx
        cachePathOverride: Quickshell.shellPath("rates.json")
        autoRefresh: false
    }
    Timer {
        interval: 25
        repeat: true
        running: true
        property int stage: 0
        onTriggered: {
            if (stage === 0 && fx.degraded && fx.ready && fx.describe().rateCount === 2) {
                fx.refresh();
                if (!fx.refreshing)
                    return;
                fx.enabled = false;
                stage = 1;
                interval = 600;
            } else if (stage === 1) {
                if (!fx.available && !fx.degraded && fx.reasonCode === "integration_disabled")
                    console.log("FX_CACHE_OK");
                Qt.quit();
            }
        }
    }
}
QML
if ! PATH="$tmp:$PATH" XDG_RUNTIME_DIR="$tmp" QT_QPA_PLATFORM=offscreen timeout 5 qs -p "$tmp" >"$tmp/log" 2>&1 || ! grep -q FX_CACHE_OK "$tmp/log"; then
	cat "$tmp/log" >&2
	exit 1
fi
echo 'PASS: offline FX cache and disable during refresh'
