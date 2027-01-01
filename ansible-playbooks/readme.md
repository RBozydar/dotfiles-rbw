# Ansible Playbooks

These playbooks default to a terminal/server-oriented setup. GUI packages,
desktop config, and NVIDIA-specific tooling are opt-in.

Agent-specific guidance lives in `AGENTS.md`. Operational commands and common
failure modes live in `RUNBOOK.md`.

Read the first-run safety switches in [RUNBOOK.md](RUNBOOK.md) before applying.
Run the wrapper from this directory. It installs controller dependencies
even in check mode. Use the same profile when previewing and applying.

```sh
./bootstrap.sh --tags symlinks --check
./bootstrap.sh --ask-become-pass
```

Use a normal account on Ubuntu, Arch, CachyOS, macOS and Debian 12+.
On Proxmox VE run as root and omit `--ask-become-pass`. Debian and Proxmox
automatically select the [minimal server profile](RUNBOOK.md#debian-and-proxmox-ve).
It installs six terminal utilities and links only btop and htop. SSH changes
require an explicit opt-in. Edit link mappings in `vars/links.yml`.

[Homelab SSH hardening](RUNBOOK.md#homelab-ssh-policy) adds missing GitHub
keys, sets port 666 and keeps key-based root login on Proxmox.

A fresh Mac can start from an unpacked archive. Ansible requests Apple's
Command Line Tools and waits for approval. Use `./bootstrap.sh --tags xcode`
to run this step alone.

The default local bootstrap leaves SSH policy, SSH key enrollment, system
upgrades, hardware-specific fan control and global namespace overrides opt-in.
Conflicting dotfiles stop the run unless you request backups.

Run the workstation profile when the machine should get GUI apps/config and the
NVIDIA development stack:

```sh
./bootstrap.sh --ask-become-pass --extra-vars "@vars/workstation.yml"
```

The workstation vars currently enable:

- `enable_gui`
- `enable_nvidia`

Run a work Mac profile when the machine should get GUI apps/config plus
work-only apps, local Git identity and no personal apps:

```sh
./bootstrap.sh --ask-become-pass --extra-vars "@vars/macos-work.yml"
```

Run a private Mac profile when the machine should get common apps plus personal
GUI apps:

```sh
./bootstrap.sh --ask-become-pass --extra-vars "@vars/macos-private.yml"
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
./bootstrap.sh --ask-become-pass -e enable_gui=true -e enable_nvidia=false -e enable_private_apps=false
```

The main play defaults to `localhost`, so inventory `host_vars` are not used for
the normal local bootstrap path.

Codex setup is enabled by `configure_codex`. It symlinks shared pets into
`$CODEX_HOME/pets` and merges only the curated shared keys into
`$CODEX_HOME/config.toml`. Existing Codex config, auth, sessions, caches,
marketplaces, project trust entries, and machine-local app paths are left alone.

For agent handoff on other macOS laptops, including how to verify local state
and split common, private, work, and local-only changes, see
`../docs/macos-agent-handoff.md`.
