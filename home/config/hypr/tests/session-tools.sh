#!/bin/sh
set -eu

hypr_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd -P)
TEST_ROOT=$(mktemp -d)
trap 'rm -rf "$TEST_ROOT"' EXIT HUP INT TERM
export TEST_ROOT
mkdir -p "$TEST_ROOT/bin" "$TEST_ROOT/runtime" "$TEST_ROOT/state"
PATH="$TEST_ROOT/bin:$PATH"
XDG_RUNTIME_DIR="$TEST_ROOT/runtime"
XDG_STATE_HOME="$TEST_ROOT/state"
WAYLAND_DISPLAY=wayland-test
RBW_WALLPAPER_DEFAULT_PATH="$TEST_ROOT/default image.jpg"
export PATH XDG_RUNTIME_DIR XDG_STATE_HOME WAYLAND_DISPLAY RBW_WALLPAPER_DEFAULT_PATH
touch "$RBW_WALLPAPER_DEFAULT_PATH" "$TEST_ROOT/selected image.jpg" "$TEST_ROOT/manual image.jpg"

cat >"$TEST_ROOT/bin/readlink" <<'EOF'
#!/bin/sh
case "$2" in
*/pci-0000:16:00.0-card)
	[ "${TEST_MISSING:-}" != amd ] || exit 1
	printf '%s\n' /dev/dri/card7
	;;
*/pci-0000:01:00.0-card)
	[ "${TEST_MISSING:-}" != nvidia ] || exit 1
	printf '%s\n' /dev/dri/card2
	;;
*) exit 1 ;;
esac
EOF
cat >"$TEST_ROOT/bin/uwsm" <<'EOF'
#!/bin/sh
printf 'profile=%s\nAQ_DRM_DEVICES=%s\nuwsm=%s\n' "$RBW_GPU_PROFILE" "$AQ_DRM_DEVICES" "$*"
EOF
cat >"$TEST_ROOT/bin/awww" <<'EOF'
#!/bin/sh
case "$1" in
query)
	if [ "${TEST_START_DAEMON:-0}" = 1 ] && [ ! -f "$TEST_ROOT/daemon-ready" ]; then
		exit 1
	fi
	if [ -n "${TEST_QUERY_IMAGE:-}" ]; then
		printf 'DP-9: 5120x2160, scale: 1, currently displaying: image: %s\n' "$TEST_QUERY_IMAGE"
	else
		printf 'DP-9: 5120x2160, scale: 1, currently displaying: color: 000000\n'
	fi
	;;
img)
	printf '%s\n' "$@" >"$TEST_ROOT/image-args"
	count=0
	[ ! -f "$TEST_ROOT/image-count" ] || count=$(cat "$TEST_ROOT/image-count")
	count=$((count + 1))
	printf '%s\n' "$count" >"$TEST_ROOT/image-count"
	[ "$count" -gt "${TEST_IMAGE_FAILURES:-0}" ]
	;;
*) exit 2 ;;
esac
EOF
cat >"$TEST_ROOT/bin/awww-daemon" <<'EOF'
#!/bin/sh
touch "$TEST_ROOT/daemon-ready"
# Stay alive long enough to catch a restore lock inherited by the daemon.
sleep 2
EOF
chmod +x "$TEST_ROOT/bin/"*

assert_equal() {
	if [ "$1" != "$2" ]; then
		printf 'FAIL: %s\nExpected: %s\nActual: %s\n' "$3" "$2" "$1" >&2
		exit 1
	fi
}

launcher="$hypr_dir/scripts/gpu-session.sh"
restore="$hypr_dir/scripts/restore-wallpaper.sh"
assert_equal "$(sh "$launcher" amd --check)" 'profile=amd
AQ_DRM_DEVICES=/dev/dri/card7' 'AMD resolves after card renumbering'
assert_equal "$(sh "$launcher" nvidia)" 'profile=nvidia
AQ_DRM_DEVICES=/dev/dri/card2:/dev/dri/card7
uwsm=start -e -D Hyprland hyprland.desktop' 'NVIDIA priority and environment reach UWSM'
if TEST_MISSING=amd sh "$launcher" amd --check >"$TEST_ROOT/error" 2>&1; then
	printf 'FAIL: missing AMD GPU must stop startup\n' >&2
	exit 1
fi
if TEST_MISSING=nvidia sh "$launcher" nvidia --check >"$TEST_ROOT/error" 2>&1; then
	printf 'FAIL: missing NVIDIA GPU must stop NVIDIA startup\n' >&2
	exit 1
fi
TEST_MISSING=nvidia sh "$launcher" amd --check >/dev/null
if sh "$launcher" amd --invalid >"$TEST_ROOT/error" 2>&1; then
	printf 'FAIL: unknown option must fail\n' >&2
	exit 1
fi
printf 'PASS: GPU mapping, priority, UWSM environment and missing-device errors\n'

jq -n --arg path "$TEST_ROOT/selected image.jpg" \
	'{wallpaper: {history: [{path: $path}], cursor: 0}}' \
	>"$XDG_STATE_HOME/rbw-shell.settings.state.json"
sh "$restore"
assert_equal "$(tail -n 1 "$TEST_ROOT/image-args")" "$TEST_ROOT/selected image.jpg" 'saved wallpaper with spaces'

printf 'malformed JSON\n' >"$XDG_STATE_HOME/rbw-shell.settings.state.json"
TEST_QUERY_IMAGE="$TEST_ROOT/manual image.jpg" sh "$restore"
assert_equal "$(tail -n 1 "$TEST_ROOT/image-args")" "$TEST_ROOT/manual image.jpg" 'manual wallpaper survives absent state'

printf '{"wallpaper":{"history":[{"path":"/missing/image.jpg"}],"cursor":0}}\n' \
	>"$XDG_STATE_HOME/rbw-shell.settings.state.json"
printf '0\n' >"$TEST_ROOT/image-count"
TEST_IMAGE_FAILURES=2 sh "$restore"
assert_equal "$(tail -n 1 "$TEST_ROOT/image-args")" "$RBW_WALLPAPER_DEFAULT_PATH" 'missing wallpaper falls back'
assert_equal "$(cat "$TEST_ROOT/image-count")" 3 'new output registration retries'

printf '0\n' >"$TEST_ROOT/image-count"
TEST_START_DAEMON=1 sh "$restore"
sh "$restore"
assert_equal "$(cat "$TEST_ROOT/image-count")" 2 'daemon does not retain the restore lock'
printf 'PASS: saved/manual/default wallpaper, retry timing and daemon lock release\n'
