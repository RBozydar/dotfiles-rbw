Manual commands

Set the repo root once for the commands below:

```
export DOTFILES_REPO_ROOT="/absolute/path/to/your/dotfiles-repo"
```

```
sudo cp ~/.config/wallpapers/webb_nebula_2560.png /usr/share/pixmap
sudo cp "$DOTFILES_REPO_ROOT/misc/etc/lightdm/lightdm-gtk-greeter.conf" /etc/lightdm/lightdm-gtk-greeter.conf
```

### AIO - Liquid CTL
Copy [liquidctl rules](https://github.com/liquidctl/liquidctl/blob/main/extra/linux/71-liquidctl.rules)
to ```/etc/udev/rules.d/71-liquidctl.rules```

Add systemd service
```
[Unit]
Description=AIO startup service

[Service]
Type=oneshot
ExecStart=liquidctl initialize all

[Install]
WantedBy=default.target
```

execute this
```
# systemctl daemon-reload
# systemctl start liquidcfg
# systemctl enable liquidcfg
```

Fix timezone with Windows
```
timedatectl set-local-rtc 1 --adjust-system-clock
```

### Codex sandbox / bubblewrap
See [the runbook](RUNBOOK.md#first-run-and-safety-switches) for the opt-in
Ubuntu namespace policy and migration instructions. This setting affects the
entire host.
