#!/bin/sh

set -eu

script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
root_dir=$(dirname "$script_dir")
runtime_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
hypr_dir="$runtime_dir/hypr"

resolve_signature() {
	if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && [ -S "$hypr_dir/$HYPRLAND_INSTANCE_SIGNATURE/.socket.sock" ]; then
		printf '%s\n' "$HYPRLAND_INSTANCE_SIGNATURE"
		return
	fi

	newest=
	for path in "$hypr_dir"/*; do
		[ -S "$path/.socket.sock" ] || continue
		if [ -z "$newest" ] || [ "$path" -nt "$newest" ]; then
			newest=$path
		fi
	done
	[ -n "$newest" ] || return 1
	basename "$newest"
}

hypr_config_provider() {
	hyprctl status 2>/dev/null | sed -n 's/^configProvider:[[:space:]]*//p' | sed -n '1p'
}

lua_string_literal_body() {
	printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

hypr_dispatch_exec() {
	exec_command=$1

	if [ "$(hypr_config_provider || true)" = "lua" ]; then
		escaped_command=$(lua_string_literal_body "$exec_command")
		hyprctl dispatch "hl.dsp.exec_cmd(\"$escaped_command\")"
		return $?
	fi

	hyprctl dispatch exec "$exec_command"
}

HYPRLAND_INSTANCE_SIGNATURE="$(resolve_signature)"
export HYPRLAND_INSTANCE_SIGNATURE

restart_command="pkill -x mako || true; pkill -x dunst || true; pkill -x swaync || true; pkill -x qs || true; qs -p $root_dir"
hypr_dispatch_exec "$restart_command"
