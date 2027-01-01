#!/bin/sh
set -eu

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_RUNTIME_DIR="$tmp" PATH="$tmp:$PATH" HYPRLAND_INSTANCE_SIGNATURE=old
cat >"$tmp/hyprctl" <<'MOCK'
#!/bin/sh
case "$1" in
status) echo 'configProvider: lua' ;;
dispatch) echo "$HYPRLAND_INSTANCE_SIGNATURE" ;;
*) exit 1 ;;
esac
MOCK
chmod +x "$tmp/hyprctl"
for instance in old new; do
	mkdir -p "$tmp/hypr/$instance"
	node -e 'require("net").createServer().listen(process.argv[1], () => process.exit(0))' "$tmp/hypr/$instance/.socket.sock"
done
touch -t 202001010000 "$tmp/hypr/old/.socket.sock"
touch -t 202001010000 "$tmp/hypr/new"
selected=$(sh "$(dirname "$0")/../scripts/restart-quickshell.sh")
test "$selected" = new
echo 'PASS: newest Hyprland socket wins over inherited signature and directory timestamp'
