# Ansible Playbooks

These playbooks default to a terminal/server-oriented setup. GUI packages,
desktop config, and NVIDIA-specific tooling are opt-in.

Agent-specific guidance lives in `AGENTS.md`. Operational commands and common
failure modes live in `RUNBOOK.md`.

Read the first-run safety switches in [RUNBOOK.md](RUNBOOK.md) before applying.
Install Galaxy dependencies, then preview shared links as your normal user.
Use `--ask-become-pass` when sudo requires a password.

```sh
ansible-galaxy install -r requirements.yml
ansible-playbook main.yml --tags symlinks --check
```

The default local bootstrap leaves SSH policy, SSH key enrollment, system
upgrades, hardware-specific fan control and global namespace overrides opt-in.
Conflicting dotfiles stop the run unless you request backups.

Run the default local bootstrap from this directory:

```sh
ansible-playbook main.yml
```

Run the workstation profile when the machine should get GUI apps/config and the
NVIDIA development stack:

```sh
ansible-playbook main.yml --extra-vars "@vars/workstation.yml"
```

The workstation vars currently enable:

- `enable_gui`
- `enable_nvidia`

Run a work Mac profile when the machine should get GUI apps/config plus
work-only apps, local Git identity and no personal apps:

```sh
ansible-playbook main.yml --extra-vars "@vars/macos-work.yml"
```

Run a private Mac profile when the machine should get common apps plus personal
GUI apps:

```sh
ansible-playbook main.yml --extra-vars "@vars/macos-private.yml"
```

The private Mac profile adds apps such as Home Assistant, IINA, Moonlight,
Proton VPN, Spotify, Transmission, WhatsApp, and WiFiman.

macOS container tooling uses Colima plus the Docker CLI packages. Docker Desktop
is intentionally not managed.

macOS defaults are applied by `files/macos/defaults.sh` when
`configure_macos_defaults` is true. The script contains one commented setting per
command so machine preferences can be reviewed before running. Disable this pass
with `-e configure_macos_defaults=false`.

You can also pass either flag directly for one-off runs:

```sh
ansible-playbook main.yml -e enable_gui=true -e enable_nvidia=false -e enable_private_apps=false
```

The main play defaults to `localhost`, so inventory `host_vars` are not used for
the normal local bootstrap path.

Codex setup is enabled by `configure_codex`. It symlinks shared pets into
`$CODEX_HOME/pets` and merges only the curated shared keys into
`$CODEX_HOME/config.toml`. Existing Codex config, auth, sessions, caches,
marketplaces, project trust entries, and machine-local app paths are left alone.

Claude setup is enabled by `configure_claude`. It merges shared settings from
`home/config/claude/settings.json` into `~/.claude/settings.json` instead of
symlinking the whole file. Existing local Claude settings are preserved; shared
dict entries are updated, missing list items are appended, and stale local
entries are not removed.

For agent handoff on other macOS laptops, including how to verify local state
and split common, private, work, and local-only changes, see
`../docs/macos-agent-handoff.md`.
