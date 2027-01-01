#!/bin/sh
set -eu

script=$(dirname "$0")/../scripts/tray-invoke.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH" calls="$tmp/calls"

cat >"$tmp/dbus-send" <<'MOCK'
#!/bin/sh
case "$*" in
*RegisteredStatusNotifierItems*)
	echo 'string ":1.1/StatusNotifierItem"'
	if [ "$scenario" = duplicate ]; then echo 'string ":1.2/StatusNotifierItem"'; fi
	;;
*string:Id) echo 'variant string "test-item"' ;;
*)
	printf '%s\n' "$6" >>"$calls"
	case "$*" in *--print-reply*) ;; *) exit 0 ;; esac
	case "$scenario:$6" in
	timeout:*) echo org.freedesktop.DBus.Error.NoReply >&2; exit 1 ;;
	unsupported:*.Activate) echo org.freedesktop.DBus.Error.UnknownMethod >&2; exit 1 ;;
	esac
	;;
esac
MOCK
chmod +x "$tmp/dbus-send"
scenario=unsupported sh "$script" test-item Activate 10 20
test "$(cat "$calls")" = 'org.kde.StatusNotifierItem.Activate
org.kde.StatusNotifierItem.SecondaryActivate'

: >"$calls"
scenario="timeout" sh "$script" test-item Activate 10 20
test "$(cat "$calls")" = 'org.kde.StatusNotifierItem.Activate'

: >"$calls"
if scenario=duplicate sh "$script" test-item Activate 10 20; then exit 1; fi
test ! -s "$calls"
echo 'PASS: unsupported tray action, ambiguous delivery and duplicate IDs'
