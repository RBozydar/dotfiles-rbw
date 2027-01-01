#!/bin/sh
set -eu

root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_RUNTIME_DIR="$tmp" XDG_CONFIG_HOME="$tmp" XDG_STATE_HOME="$tmp" QT_QPA_PLATFORM=offscreen
cp "$root/system/adapters/persistence/FilePersistenceAdapter.qml" "$root/system/adapters/persistence/settings-file-migrations.js" "$tmp/"
config="$tmp/rbw-shell.settings.config.json"
state="$tmp/rbw-shell.settings.state.json"
echo '{"integrations":{"launcherFxEnabled":false}}' >"$config"
echo '{"wallpaper":{"history":[{"path":"/a.jpg"},{"path":"/b.jpg"}],"cursor":0}}' >"$state"
cat >"$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
ShellRoot {
    FilePersistenceAdapter { id: store }
    Component.onCompleted: {
        const phase = Quickshell.env("PHASE");
        const snapshot = store.readSnapshot("shell");
        const source = phase === "recover" ? "backup" : "primary";
        const updated = phase === "reload";
        if (!snapshot || snapshot.meta.configSource !== source || snapshot.meta.stateSource !== source
            || snapshot.config.integrations.launcherFxEnabled !== updated
            || snapshot.state.wallpaper.cursor !== (updated ? 1 : 0)
            || snapshot.state.wallpaper.history[1].path !== "/b.jpg"
            || snapshot.generation !== (phase === "save" ? 0 : 1))
            return;
        if (phase === "save") {
            snapshot.config.integrations.launcherFxEnabled = true;
            snapshot.state.wallpaper.cursor = 1;
            if (!store.writeSnapshot("shell", snapshot).saved)
                return;
        }
        console.log("SNAPSHOT_OK");
    }
    Timer { running: true; interval: 20; onTriggered: Qt.quit() }
}
QML
for phase in save reload recover; do
	if [ "$phase" = recover ]; then
		echo '{' >"$config"
		echo '{' >"$state"
	fi
	if ! PHASE="$phase" timeout 5 qs -p "$tmp" >"$tmp/log" 2>&1 || ! grep -q SNAPSHOT_OK "$tmp/log"; then
		echo "Snapshot $phase failed" >&2
		cat "$tmp/log" >&2
		exit 1
	fi
done
echo 'PASS: settings startup, persisted generation, wallpaper cursor and backup recovery'
