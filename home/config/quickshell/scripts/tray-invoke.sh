#!/bin/sh
# A failed lookup or unsupported method lets the caller use the native tray item.
set -eu

target=$1
method=$2
x=$3
y=$4

call() {
	dbus-send --session --print-reply --reply-timeout=1000 "$@"
}

strings() {
	sed -n 's/.*string "\([^"]*\)".*/\1/p'
}

items=$(call --dest=org.kde.StatusNotifierWatcher /StatusNotifierWatcher \
	org.freedesktop.DBus.Properties.Get string:org.kde.StatusNotifierWatcher string:RegisteredStatusNotifierItems | strings)
match=
while IFS= read -r item; do
	[ -n "$item" ] || continue
	id=$(call --dest="${item%%/*}" "/${item#*/}" org.freedesktop.DBus.Properties.Get \
		string:org.kde.StatusNotifierItem string:Id | strings)
	[ "$id" = "$target" ] || continue
	# IDs need not be unique. Defer to the actual clicked object on ambiguity.
	[ -z "$match" ] || exit 1
	match=$item
done <<ITEMS
$items
ITEMS
[ -n "$match" ] || exit 1

invoke() {
	name=$1
	shift
	if error=$(call --dest="${match%%/*}" "/${match#*/}" "org.kde.StatusNotifierItem.$name" "$@" 2>&1); then
		exit 0
	fi
	case "$error" in
	*UnknownMethod* | *NotSupported*) return 0 ;;
	*NoReply* | *Timeout*) exit 0 ;; # The click may already have been delivered.
	*) exit 1 ;;
	esac
}

case "$method" in
Activate | SecondaryActivate | ContextMenu) invoke "$method" "int32:$x" "int32:$y" ;;
*) exit 1 ;;
esac
if [ "$method" != Activate ]; then
	invoke Activate "int32:$x" "int32:$y"
fi
if [ "$method" != SecondaryActivate ]; then
	invoke SecondaryActivate "int32:$x" "int32:$y"
fi
invoke XAyatanaSecondaryActivate "uint32:$(date +%s)"
exit 1
