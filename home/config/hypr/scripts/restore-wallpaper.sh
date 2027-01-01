#!/bin/sh
set -eu

case "${1:-}" in
-h | --help)
	printf '%s\n' 'Usage: restore-wallpaper.sh' \
		'Restore the selected wallpaper after login or a display change.' \
		'Example: ~/.config/hypr/scripts/restore-wallpaper.sh'
	exit 0
	;;
'') ;;
*)
	printf 'Usage: restore-wallpaper.sh\n' >&2
	exit 2
	;;
esac

: "${XDG_RUNTIME_DIR:?Run this inside a Wayland session}"
: "${WAYLAND_DISPLAY:?Run this inside a Wayland session}"
command -v awww >/dev/null

# Coalesce startup, config reload and monitor-layout events into one restore.
exec 9>"$XDG_RUNTIME_DIR/rbw-wallpaper-$WAYLAND_DISPLAY.lock"
flock -n 9 || exit 0
sleep 0.4

if ! awww query >/dev/null 2>&1; then
	awww-daemon >"$XDG_RUNTIME_DIR/rbw-wallpaper-daemon.log" 2>&1 9>&- &
fi

state_path="${XDG_STATE_HOME:-$HOME/.local/state}/rbw-shell.settings.state.json"
path=''
if [ -f "$state_path" ]; then
	path=$(jq -er '
		.wallpaper | .history as $history |
		select(($history | type) == "array" and ($history | length) > 0) |
		(.cursor // (($history | length) - 1)) as $cursor |
		$history[([$cursor, 0] | max) | ([., (($history | length) - 1)] | min)].path |
		select(type == "string" and startswith("/"))
	' "$state_path" 2>/dev/null) || path=''
fi

attempt=0
until awww query >/dev/null 2>&1; do
	attempt=$((attempt + 1))
	if [ "$attempt" -ge 30 ]; then
		printf 'restore-wallpaper: awww did not become ready.\n' >&2
		exit 1
	fi
	sleep 0.1
done

# Preserve a manually selected image when shell history is empty, including
# when the old connector's awww cache has no entry for the newly added output.
if [ -z "$path" ] || [ ! -f "$path" ]; then
	path=$(awww query | sed -n 's/^.*currently displaying: image: //p' | head -n 1)
fi
if [ -z "$path" ] || [ ! -f "$path" ]; then
	script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)
	path="${RBW_WALLPAPER_DEFAULT_PATH:-$script_dir/../../../../wallpapers/m31.jpg}"
fi
if [ ! -f "$path" ]; then
	printf 'restore-wallpaper: wallpaper file missing: %s\n' "$path" >&2
	exit 1
fi

# The compositor event can precede awww registering the new output.
attempt=0
until awww img --transition-type none "$path"; do
	attempt=$((attempt + 1))
	if [ "$attempt" -ge 20 ]; then
		printf 'restore-wallpaper: failed to apply %s\n' "$path" >&2
		exit 1
	fi
	sleep 0.1
done
