# Hyprland GPU profiles

At the login screen select:

- **Hyprland (AMD - free NVIDIA VRAM)**: Hyprland uses only the Radeon 610M.
  NVIDIA remains usable by applications and CUDA workloads.
- **Hyprland (NVIDIA - RTX 5090)**: NVIDIA renders the desktop; displays on
  either GPU work, so the monitor can remain connected to AMD.

Save work and log out before changing profiles. The existing packaged Hyprland
sessions remain available. Both new profiles use UWSM and the packaged
`start-hyprland` watchdog.

## Stable GPU selection

`../scripts/gpu-session.sh` resolves these PCI identities at every login:

| GPU | PCI address | Devices used by profile |
| --- | --- | --- |
| AMD Radeon 610M | `0000:16:00.0` | AMD profile: AMD only |
| NVIDIA RTX 5090 | `0000:01:00.0` | NVIDIA profile: NVIDIA first, AMD second |

Resolved `/dev/dri/cardN` paths are passed to `AQ_DRM_DEVICES` before UWSM
captures the login environment. This tolerates changes to card numbering and
avoids the colons in PCI symlink names being interpreted as device separators.
If PCI addresses change after a hardware/firmware change, update the launcher.
A missing required GPU stops startup with an error rather than choosing another
GPU silently.

Check without launching anything:

```sh
~/.config/hypr/scripts/gpu-session.sh amd --check
~/.config/hypr/scripts/gpu-session.sh nvidia --check
```

## Installation

The Hyprland config is already symlinked into `~/.config/hypr`. The `.desktop`
entries point to this repository's launcher, matching the existing configuration.
Install the two entries into Plasma Login's system session directory:

```sh
sudo install -m 644 \
  /home/rbw/repo/dotfiles-rbw/home/config/hypr/sessions/hyprland-amd.desktop \
  /home/rbw/repo/dotfiles-rbw/home/config/hypr/sessions/hyprland-nvidia.desktop \
  /usr/share/wayland-sessions/
```

Do not restart the display manager while working; choose a profile at the next
login. To remove the entries, delete only those two installed `.desktop` files.

Use **Super+Shift+M** (`uwsm stop`) to log out gracefully. Avoid
`loginctl terminate-user`: it kills every session for the user, including SSH,
and can leave Plasma Login without a greeter. If that has already happened,
recover from SSH with `sudo systemctl restart plasmalogin`.

## Wallpaper restoration

`../scripts/restore-wallpaper.sh` runs on session startup, config reload, and
monitor-layout changes (including reconnecting a display under a new connector
name). It restores the current shell wallpaper-history selection, otherwise
keeps an image already reported by `awww`, otherwise uses `wallpapers/m31.jpg`.
It starts `awww-daemon` if needed, coalesces overlapping events, and retries while
the new output registers. It applies the same image to all outputs without a
transition and does not restart Quickshell.

Manual restore:

```sh
~/.config/hypr/scripts/restore-wallpaper.sh
```

Dependencies: `uwsm`, `start-hyprland`, `awww`, `jq`, `flock`, and `readlink`.
Run regression checks with `sh ~/.config/hypr/tests/session-tools.sh`.

References: [UWSM](https://github.com/Vladimir-csp/uwsm),
[Hyprland GPU selection](https://wiki.hypr.land/configuring/core/environment-variables/),
[Hyprland monitor events](https://wiki.hypr.land/0.57.0/configuring/core/advanced-configuration/events/).
