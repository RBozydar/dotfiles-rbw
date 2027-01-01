import Quickshell
import Quickshell.Io

Scope {
    id: root

    function focusOrLaunchSteam(): bool {
        if (activationProcess.running)
            return false;

        activationProcess.command = ["sh", "-lc", ["focus_steam_window() {", "  command -v hyprctl >/dev/null 2>&1 || return 1", "  command -v jq >/dev/null 2>&1 || return 1", "  CLIENT=$(hyprctl clients -j 2>/dev/null | jq -r '[.[] | select(((.class // \"\") | ascii_downcase) == \"steam\")][0] // empty')", "  [ -n \"$CLIENT\" ] || return 1", "  ADDR=$(printf '%s' \"$CLIENT\" | jq -r '.address // empty' 2>/dev/null)", "  TARGET_WS=$(printf '%s' \"$CLIENT\" | jq -r '.workspace.id // empty' 2>/dev/null)", "  ACTIVE_WS=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // empty' 2>/dev/null)", "  if [ -n \"$TARGET_WS\" ] && [ -n \"$ACTIVE_WS\" ] && [ \"$TARGET_WS\" != \"$ACTIVE_WS\" ]; then", "    hyprctl dispatch \"hl.dsp.focus({ workspace = $TARGET_WS })\" >/dev/null 2>&1 || true", "  fi", "  [ -n \"$ADDR\" ] || return 1", "  hyprctl dispatch \"hl.dsp.focus({ window = 'address:$ADDR' })\" >/dev/null 2>&1", "}", "wait_for_steam_window() {", "  for _ in 1 2 3 4; do", "    if focus_steam_window; then", "      return 0", "    fi", "    sleep 0.35", "  done", "  return 1", "}", "if focus_steam_window; then", "  exit 0", "fi", "if command -v hyprctl >/dev/null 2>&1; then", "  hyprctl dispatch 'hl.dsp.exec_cmd(\"steam -foreground\")' >/dev/null 2>&1 || true", "  wait_for_steam_window && exit 0", "  hyprctl dispatch 'hl.dsp.exec_cmd(\"steam steam://open/main\")' >/dev/null 2>&1 || true", "  wait_for_steam_window && exit 0", "fi", "if command -v steam >/dev/null 2>&1; then", "  steam -foreground >/dev/null 2>&1 &", "  wait_for_steam_window && exit 0", "  steam steam://open/main >/dev/null 2>&1 &", "  wait_for_steam_window && exit 0", "fi", "if command -v xdg-open >/dev/null 2>&1; then", "  xdg-open steam://open/main >/dev/null 2>&1 &", "  wait_for_steam_window && exit 0", "fi", "exit 1"].join("\n")];
        activationProcess.running = true;
        return true;
    }

    Process {
        id: activationProcess

        running: false
    }
}
