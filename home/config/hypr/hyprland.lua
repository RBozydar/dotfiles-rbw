-- Hyprland 0.57.x Lua config (active configuration).
-- The .conf files are retained as a legacy reference.

-- GPU selection is supplied by scripts/gpu-session.sh before UWSM starts.

local mainMod = "SUPER"


----------------
-- MONITORS
----------------

hl.monitor({
    output = "desc:Samsung Electric Company Odyssey G75F HNTYB00024",
    mode = "5120x2160@180",
    position = "auto",
    scale = 1.3333,
})

hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = 1,
})

hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})

hl.env("GDK_SCALE", "2")


----------------
-- MY PROGRAMS
----------------

local terminal = "ghostty"
local fileManager = "thunar"
local menu = "wofi"
local screenshot_area = "hyprshot -m region"
local screenshot_window = "hyprshot -m window"
local screenshot_screen = "hyprshot -m output"


----------------
-- AUTOSTART
----------------

local function restore_wallpaper()
    hl.exec_cmd("/home/rbw/repo/dotfiles-rbw/home/config/hypr/scripts/restore-wallpaper.sh")
end

hl.on("hyprland.start", function()
    restore_wallpaper()
    hl.exec_cmd("sh -lc 'sleep 0.5; /home/rbw/repo/dotfiles-rbw/home/config/quickshell/scripts/restart-quickshell.sh'")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("sh -c 'command -v fcitx5 >/dev/null 2>&1 && exec fcitx5 -d'")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE && systemctl --user start hyprpolkitagent.service")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("blueman-applet")
    hl.exec_cmd("hyprsunset -t 4500")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
end)

hl.on("config.reloaded", restore_wallpaper)
hl.on("monitor.layout_changed", restore_wallpaper)


----------------
-- ENVIRONMENT VARIABLES
----------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_CURSOR_SIZE", "24")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")


----------------
-- LOOK AND FEEL
----------------

-- CachyOS colors
local cachylgreen = "rgba(82dcccff)"
local cachymgreen = "rgba(00aa84ff)"
local cachydgreen = "rgba(007d6fff)"
local cachylblue = "rgba(01ccffff)"
local cachymblue = "rgba(182545ff)"
local cachydblue = "rgba(111826ff)"

hl.config({
    general = {
        gaps_in = 3,
        gaps_out = 5,
        border_size = 3,
        col = {
            active_border = cachylgreen,
            inactive_border = cachymblue,
        },
        layout = "dwindle",
        snap = {
            enabled = true,
        },
    },

    decoration = {
        rounding = 4,
        active_opacity = 1.0,
        shadow = {
            enabled = false,
        },
        blur = {
            enabled = true,
            size = 2,
            passes = 1,
            xray = true,
        },
    },

    animations = {
        enabled = true,
    },
})

hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1} } })
hl.curve("linear", { type = "bezier", points = { {0, 0}, {1, 1} } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5}, {0.75, 1} } })
hl.curve("quick", { type = "bezier", points = { {0.15, 0}, {0.1, 1} } })
hl.curve("overshot", { type = "bezier", points = { {0.13, 0.99}, {0.29, 1.1} } })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })

hl.config({
    dwindle = {
        preserve_split = true,
        split_width_multiplier = 1.3,
    },

    master = {
        new_status = "master",
    },

    group = {
        col = {
            border_active = cachydgreen,
            border_inactive = cachylgreen,
            border_locked_active = cachymgreen,
            border_locked_inactive = cachydblue,
        },
        groupbar = {
            font_family = "Fira Sans",
            text_color = cachydblue,
            col = {
                active = cachydgreen,
                inactive = cachylgreen,
                locked_active = cachymgreen,
                locked_inactive = cachydblue,
            },
        },
    },

    misc = {
        font_family = "Fira Sans",
        disable_hyprland_logo = true,
        col = {
            splash = cachylgreen,
        },
        background_color = cachydblue,
        enable_swallow = true,
        swallow_regex = "^(nautilus|nemo|thunar|btrfs-assistant.)$",
        focus_on_activate = false,
        vrr = 2,
    },

    render = {
        direct_scanout = true,
    },
})


----------------
-- INPUT
----------------

hl.config({
    input = {
        -- Left Alt+Left Shift switches US/Polish; Polish uses Right Alt for diacritics.
        kb_layout = "us,pl",
        kb_options = "grp:lalt_lshift_toggle",
        follow_mouse = 2,
        float_switch_override_focus = 2,
        scroll_factor = 0.5,
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})


----------------
-- KEYBINDINGS
----------------

-- App launchers
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(menu))

-- Window management
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + Y", hl.dsp.window.pin())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.layout("swapsplit"))
hl.bind(mainMod .. " + ALT + H", hl.dsp.layout("preselect l"))
hl.bind(mainMod .. " + ALT + J", hl.dsp.layout("preselect d"))
hl.bind(mainMod .. " + ALT + K", hl.dsp.layout("preselect u"))
hl.bind(mainMod .. " + ALT + L", hl.dsp.layout("preselect r"))

-- Grouping
hl.bind(mainMod .. " + K", hl.dsp.group.toggle())
hl.bind(mainMod .. " + Tab", hl.dsp.group.next())

-- Native window switcher (Quickshell)
hl.bind("ALT + TAB", hl.dsp.exec_cmd("/home/rbw/repo/dotfiles-rbw/home/config/quickshell/scripts/shellctl window_switcher.next"))
hl.bind("ALT + SHIFT + TAB", hl.dsp.exec_cmd("/home/rbw/repo/dotfiles-rbw/home/config/quickshell/scripts/shellctl window_switcher.previous"))
hl.bind("ALT + Escape", hl.dsp.exec_cmd("/home/rbw/repo/dotfiles-rbw/home/config/quickshell/scripts/shellctl window_switcher.cancel"))
hl.bind("ALT_L", hl.dsp.exec_cmd("/home/rbw/repo/dotfiles-rbw/home/config/quickshell/scripts/shellctl window_switcher.accept"), { release = true })
hl.bind("ALT_R", hl.dsp.exec_cmd("/home/rbw/repo/dotfiles-rbw/home/config/quickshell/scripts/shellctl window_switcher.accept"), { release = true })

-- Clipboard history
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("cliphist list | wofi -d | cliphist decode | wl-copy"))
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("cliphist wipe"))

-- Color picker
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("hyprpicker -a"))

-- Screenshots
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd(screenshot_screen))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(screenshot_area))
hl.bind(mainMod .. " + ALT + SHIFT + S", hl.dsp.exec_cmd(screenshot_window))
hl.bind("Print", hl.dsp.exec_cmd(screenshot_area))
hl.bind("CTRL + Print", hl.dsp.exec_cmd(screenshot_window))
hl.bind("ALT + Print", hl.dsp.exec_cmd(screenshot_screen))

-- Gaps toggle
hl.bind(mainMod .. " + SHIFT + G", function()
    hl.config({ general = { gaps_out = 5, gaps_in = 3 } })
end)
hl.bind(mainMod .. " + G", function()
    hl.config({ general = { gaps_out = 0, gaps_in = 0 } })
end)

-- Volume (wpctl - pipewire native)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })

-- Media
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Brightness
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

-- Lock
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))

-- Night light toggle
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("pkill hyprsunset || hyprsunset -t 4500"))

-- Restart quickshell
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd("sh -lc '/home/rbw/repo/dotfiles-rbw/home/config/quickshell/scripts/restart-quickshell.sh'"))

-- Session
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("uwsm stop"))

-- Focus
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Move windows
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))

-- Mouse move/resize
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Resize submap
hl.bind(mainMod .. " + R", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    hl.bind("right", hl.dsp.window.resize({ x = 15, y = 0, relative = true }))
    hl.bind("left", hl.dsp.window.resize({ x = -15, y = 0, relative = true }))
    hl.bind("up", hl.dsp.window.resize({ x = 0, y = -15, relative = true }))
    hl.bind("down", hl.dsp.window.resize({ x = 0, y = 15, relative = true }))
    hl.bind("l", hl.dsp.window.resize({ x = 15, y = 0, relative = true }))
    hl.bind("h", hl.dsp.window.resize({ x = -15, y = 0, relative = true }))
    hl.bind("k", hl.dsp.window.resize({ x = 0, y = -15, relative = true }))
    hl.bind("j", hl.dsp.window.resize({ x = 0, y = 15, relative = true }))
    hl.bind("escape", hl.dsp.submap("reset"))
end)

-- Quick resize
hl.bind(mainMod .. " + CTRL + SHIFT + right", hl.dsp.window.resize({ x = 15, y = 0, relative = true }))
hl.bind(mainMod .. " + CTRL + SHIFT + left", hl.dsp.window.resize({ x = -15, y = 0, relative = true }))
hl.bind(mainMod .. " + CTRL + SHIFT + up", hl.dsp.window.resize({ x = 0, y = -15, relative = true }))
hl.bind(mainMod .. " + CTRL + SHIFT + down", hl.dsp.window.resize({ x = 0, y = 15, relative = true }))

-- Workspaces
hl.bind(mainMod .. " + 1", hl.dsp.focus({ workspace = "1" }))
hl.bind(mainMod .. " + 2", hl.dsp.focus({ workspace = "2" }))
hl.bind(mainMod .. " + 3", hl.dsp.focus({ workspace = "3" }))
hl.bind(mainMod .. " + 4", hl.dsp.focus({ workspace = "4" }))
hl.bind(mainMod .. " + 5", hl.dsp.focus({ workspace = "5" }))
hl.bind(mainMod .. " + 6", hl.dsp.focus({ workspace = "6" }))
hl.bind(mainMod .. " + 7", hl.dsp.focus({ workspace = "7" }))
hl.bind(mainMod .. " + 8", hl.dsp.focus({ workspace = "8" }))
hl.bind(mainMod .. " + 9", hl.dsp.focus({ workspace = "9" }))
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = "10" }))

-- Move window to workspace (follow)
hl.bind(mainMod .. " + CTRL + 1", hl.dsp.window.move({ workspace = "1", follow = true }))
hl.bind(mainMod .. " + CTRL + 2", hl.dsp.window.move({ workspace = "2", follow = true }))
hl.bind(mainMod .. " + CTRL + 3", hl.dsp.window.move({ workspace = "3", follow = true }))
hl.bind(mainMod .. " + CTRL + 4", hl.dsp.window.move({ workspace = "4", follow = true }))
hl.bind(mainMod .. " + CTRL + 5", hl.dsp.window.move({ workspace = "5", follow = true }))
hl.bind(mainMod .. " + CTRL + 6", hl.dsp.window.move({ workspace = "6", follow = true }))
hl.bind(mainMod .. " + CTRL + 7", hl.dsp.window.move({ workspace = "7", follow = true }))
hl.bind(mainMod .. " + CTRL + 8", hl.dsp.window.move({ workspace = "8", follow = true }))
hl.bind(mainMod .. " + CTRL + 9", hl.dsp.window.move({ workspace = "9", follow = true }))
hl.bind(mainMod .. " + CTRL + 0", hl.dsp.window.move({ workspace = "10", follow = true }))
hl.bind(mainMod .. " + CTRL + left", hl.dsp.window.move({ workspace = "-1", follow = true }))
hl.bind(mainMod .. " + CTRL + right", hl.dsp.window.move({ workspace = "+1", follow = true }))

-- Move window to workspace (silent)
hl.bind(mainMod .. " + SHIFT + 1", hl.dsp.window.move({ workspace = "1", follow = false }))
hl.bind(mainMod .. " + SHIFT + 2", hl.dsp.window.move({ workspace = "2", follow = false }))
hl.bind(mainMod .. " + SHIFT + 3", hl.dsp.window.move({ workspace = "3", follow = false }))
hl.bind(mainMod .. " + SHIFT + 4", hl.dsp.window.move({ workspace = "4", follow = false }))
hl.bind(mainMod .. " + SHIFT + 5", hl.dsp.window.move({ workspace = "5", follow = false }))
hl.bind(mainMod .. " + SHIFT + 6", hl.dsp.window.move({ workspace = "6", follow = false }))
hl.bind(mainMod .. " + SHIFT + 7", hl.dsp.window.move({ workspace = "7", follow = false }))
hl.bind(mainMod .. " + SHIFT + 8", hl.dsp.window.move({ workspace = "8", follow = false }))
hl.bind(mainMod .. " + SHIFT + 9", hl.dsp.window.move({ workspace = "9", follow = false }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = "10", follow = false }))

-- Scroll workspaces
hl.bind(mainMod .. " + PERIOD", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + COMMA", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + slash", hl.dsp.focus({ workspace = "previous" }))

-- Special workspace
hl.bind(mainMod .. " + minus", hl.dsp.window.move({ workspace = "special", follow = true }))
hl.bind(mainMod .. " + equal", hl.dsp.workspace.toggle_special("special"))
hl.bind(mainMod .. " + F1", hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mainMod .. " + ALT + SHIFT + F1", hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))

hl.config({
    binds = {
        allow_workspace_cycles = true,
        workspace_back_and_forth = false,
        workspace_center_on = true,
        movefocus_cycles_fullscreen = true,
        window_direction_monitor_fallback = true,
    },
})


----------------
-- WINDOWS AND WORKSPACES
----------------

-- Workspace rules
hl.workspace_rule({ workspace = "w[tv1-10]", gaps_out = 5, gaps_in = 3 })
hl.workspace_rule({ workspace = "f[1]", gaps_out = 5, gaps_in = 3 })

-- Layer rules
hl.layer_rule({
    name = "anim-logout",
    match = { namespace = "logout_dialog" },
    animation = "slide top",
})

hl.layer_rule({
    name = "anim-waybar",
    match = { namespace = "waybar" },
    animation = "slide down",
})

hl.layer_rule({
    name = "anim-wallpaper",
    match = { namespace = "wallpaper" },
    animation = "fade 50%",
})

-- Window rules
hl.window_rule({
    name = "float-pavucontrol",
    match = { class = "^(org.pulseaudio.pavucontrol)$" },
    float = true,
})

hl.window_rule({
    name = "float-pip",
    match = { title = "^(Picture in picture|Picture-in-Picture)$" },
    float = true,
    size = {960, 540},
})

hl.window_rule({
    name = "float-dialogs",
    match = { title = "^(Save File|Open File)$" },
    float = true,
})

hl.window_rule({
    name = "float-blueman",
    match = { class = "^(blueman-manager)$" },
    float = true,
})

hl.window_rule({
    name = "float-portals",
    match = { class = "^(xdg-desktop-portal-gtk|xdg-desktop-portal-kde|xdg-desktop-portal-hyprland)(.*)$" },
    float = true,
})

hl.window_rule({
    name = "float-polkit",
    match = { class = "^(polkit-gnome-authentication-agent-1|hyprpolkitagent|org.org.kde.polkit-kde-authentication-agent-1)(.*)$" },
    float = true,
})

hl.window_rule({
    name = "float-cachyos",
    match = { class = "^(CachyOSHello|zenity)$" },
    float = true,
})

hl.window_rule({
    name = "float-steam-updater",
    match = { title = "^(Steam - Self Updater)$" },
    float = true,
})

hl.window_rule({
    name = "opacity-filemanager",
    match = { class = "^(thunar|nemo)$" },
    opacity = "0.92",
})

hl.window_rule({
    name = "opacity-discord",
    match = { class = "^(discord|armcord|webcord)$" },
    opacity = "0.96",
})

hl.window_rule({
    name = "noblur-firefox",
    match = { class = "^(org.mozilla.firefox)$" },
    no_blur = true,
})

hl.window_rule({
    name = "suppress-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})
