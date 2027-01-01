# Ansible Playbook Runbook

Use this runbook when applying or changing the playbooks.

## Setup

From a trusted checkout, run `./bootstrap.sh` in `ansible-playbooks/`. Use the
account that will own the files. Only Proxmox VE runs locally as root. Use
`--ask-become-pass` on accounts that need a sudo password.

```sh
./bootstrap.sh --tags symlinks --check
./bootstrap.sh --ask-become-pass
./bootstrap.sh --ask-become-pass -e @vars/workstation.yml
./bootstrap.sh --ask-become-pass -e @vars/macos-work.yml
./bootstrap.sh --ask-become-pass -e @vars/macos-private.yml
```

Choose one profile. Pass its `-e` flag during the preview too. The wrapper
forwards options to `ansible-playbook main.yml` and resolves paths from the
playbook directory. Even with `--check`, the wrapper installs missing controller
dependencies and Galaxy content. Use an existing Ansible setup for a read-only
link preview.

- Debian 12+ uses Debian's Ansible Core, python3-apt, Git, CA certificates
  and just the security role. Keep the system's APT sources usable.
- Ubuntu, Arch, CachyOS and macOS use uv, managed Python 3.13 and an isolated
  Ansible Core 2.22.1 under `~/.local/share/dotfiles-rbw/bootstrap/venv`.
  The wrapper installs uv from Astral if missing. Activate the environment
  for direct Ansible commands with
  `. ~/.local/share/dotfiles-rbw/bootstrap/venv/bin/activate`.
- Linux targets are x86-64. Ubuntu needs Universe and Multiverse enabled.
  CUDA on Ubuntu requires 24.04. Start Arch and CachyOS from a current system.
- On a fresh Mac, unpack the repository archive if Git is unavailable.
  The wrapper installs only Galaxy collections on macOS. Ansible checks
  the active developer directory, launches Apple's Command Line Tools installer
  when needed and waits up to 30 minutes for you to approve and finish it.
  Use `./bootstrap.sh --tags xcode` to do that step alone. Check mode skips
  the prompt. Full Xcode is optional. If Homebrew needs sudo, run `sudo -v`
  just before setup.

For a separate Ansible installation or to run the full test suite, install
the roles and collections after Git is available.

```sh
ansible-galaxy install -r requirements.yml
```

If Ansible tries to write outside the sandbox during local validation, redirect
its temp paths:

```sh
export ANSIBLE_LOCAL_TEMP=/private/tmp/ansible-local
export ANSIBLE_REMOTE_TEMP=/tmp/ansible-remote
```

## Debian and Proxmox VE

Both use the minimal server profile. Proxmox is detected by `/usr/bin/pveversion`
on Debian. A Debian guest runs as a normal user even when its host runs Proxmox.
Use a root-owned checkout on the hypervisor. Run the following locally as root
on Proxmox, or add `--ask-become-pass` on plain Debian when needed.

```sh
./bootstrap.sh --check --diff
./bootstrap.sh
```

This installs btop, htop, jq, mc, rsync and tmux and links only the two monitor
configs. It leaves the shell, repositories, system upgrades and developer tools
alone. GUI, GPU, upgrades and manual `ssh_authorized_keys` are disabled. Existing
files follow the backup rules below. Use `--tags packages` to skip links.

SSH is unchanged by default. Before opting in, review the [SSH policy](#homelab-ssh-policy)
and GitHub keys, allow TCP 666 from your management network and verify key
login. Keep console access and a second session open, then run

```sh
./bootstrap.sh --tags security -e enable_security_role=true --check --diff
./bootstrap.sh --tags security -e enable_security_role=true
```

This requires an existing SSH server and an authorized key for the account.
It adds missing GitHub keys, sets port 666 and restricts SSH to the current
account. Test a new connection before closing the session.
For a remote rollout, see [Homelab SSH policy](#homelab-ssh-policy).

## First run and safety switches

- Check the intended checkout and profile with `--tags symlinks --check` first.
  All sources must exist. Existing files, directories and different links stop
  linking before any replacement. Move conflicts aside manually or review the
  planned links with `-e backup_existing_dotfiles=true --check --tags symlinks`
  and use the same flag on apply. The latter saves originals in private
  `.dotfiles-backup-*` directories beside their old paths. A conflicting
  legacy repo path must always be resolved manually. To restore an original,
  verify the new path is the managed symlink, unlink just that link and move
  the saved original back.
- On work Macs keep `~/.gitconfig` local. Replace any previous personal repo
  link with local work settings before running. Review previously authorized
  SSH keys and existing NVIDIA pip links separately. Disabling a profile does
  not remove old keys, packages, links or system settings.
- The default bootstrap leaves authorized keys alone. On Ubuntu, Arch and
  private Macs, use `ssh_authorized_keys` for manual enrollment. Work Macs
  skip enrollment. Opting into Linux SSH hardening also adds missing
  [GitHub keys](#homelab-ssh-policy).
- On Ubuntu and Arch the opt-in full security role manages Fail2Ban, automatic
  updates, port 666 and the user allowlist. Check firewall access, keep
  console access and a second session, and verify key login first. Then run
  `ansible-playbook main.yml --tags security -e enable_security_role=true`
  locally. The key-file check cannot prove the client owns a working key.
  Confirm the new port and login before closing the original session. For
  homelab SSH changes use the separate play below.
- System upgrades require `-e upgrade_system_packages=true`. Keep Arch current
  with full upgrades. AUR builds temporarily grant the dedicated builder
  passwordless pacman access. The cleanup removes the managed rule, including
  on failure. Check the sudoers drop-in after a hard interruption.
  Put machine-specific kernel headers and CPU microcode
  in `arch_host_packages`. Enable the NCT6687 driver only on matching hardware
  with `enable_nct6687: true` and matching headers.
- Ubuntu's optional `enable_codex_sandbox_overrides` requires `configure_codex`
  and relaxes namespace restrictions for **all users**. Prefer the normal
  distro policy. If migrating an earlier installation, inspect
  `/etc/sysctl.d/99-codex-sandbox.conf` and the live sysctls. Remove only
  previously managed overrides after reviewing local requirements, then
  reboot and verify the distribution defaults. Turning off the flag alone
  leaves existing settings in place.

## Profiles

Edit `vars/links.yml` to change the symlinks for each profile. Destinations
are relative to the user's home and sources are relative to the checkout's
`home/` directory. The Python helper checks paths, preserves conflicts on
request and creates the links.

Run from `ansible-playbooks/`.

Default terminal/server-oriented local setup:

```sh
ansible-playbook main.yml
```

Linux workstation with GUI and NVIDIA stack:

```sh
ansible-playbook main.yml --extra-vars "@vars/workstation.yml"
```

Work Mac with common and work-only apps, uv tools and Poetry, without
personal apps or Miniforge by default.

```sh
ansible-playbook main.yml --extra-vars "@vars/macos-work.yml"
```

Private Mac with common apps plus personal/private apps:

```sh
ansible-playbook main.yml --extra-vars "@vars/macos-private.yml"
```

One-off flags:

```sh
ansible-playbook main.yml -e enable_gui=true -e enable_nvidia=false -e enable_private_apps=false
ansible-playbook main.yml -e configure_macos_defaults=false
```

## Update And Rerun

Pull the latest playbook changes before rerunning a profile:

```sh
cd ~/repo/dotfiles-rbw/ansible-playbooks
git status --short
git pull --ff-only
ansible-galaxy install -r requirements.yml
ansible-playbook main.yml --extra-vars "@vars/macos-private.yml"
```

Preserve local edits before pulling. When dependency pins change, use
`ansible-galaxy install --force -r requirements.yml` to refresh old installs.
Swap `@vars/macos-private.yml` for the profile that matches the machine.

## macOS Host Inspection

Before changing macOS package/default lists on a new laptop:

```sh
sw_vers
uname -m
xcode-select -p 2>/dev/null || true
brew --prefix 2>/dev/null || true
brew list --formula 2>/dev/null | sort
brew list --cask 2>/dev/null | sort
mas list 2>/dev/null | sort
```

Check local overlays and merge-managed app config:

```sh
test -f ~/.zsh_local && sed -n '1,160p' ~/.zsh_local
test -f ~/.zsh_secrets && echo "~/.zsh_secrets exists"
test -f ~/.codex/config.toml && sed -n '1,160p' ~/.codex/config.toml
```

Do not copy secrets or work-internal details into the repo.

## Planning And Dry Runs

List tasks before a broad run:

```sh
ansible-playbook main.yml --list-tasks
ansible-playbook main.yml --list-tasks --extra-vars "@vars/macos-work.yml"
ansible-playbook main.yml --list-tasks --extra-vars "@vars/macos-private.yml"
```

Use check mode when practical:

```sh
ansible-playbook main.yml --check --diff
ansible-playbook main.yml --check --diff --extra-vars "@vars/macos-work.yml"
ansible-playbook main.yml --check --diff --extra-vars "@vars/macos-private.yml"
```

Check mode may be imperfect for installer tasks that download tools. Call that
out in handoff notes when it happens.

## Focused Validation

Run `sh tests/verify.sh` with uv and Galaxy dependencies installed. This
checks the helper fixtures, active plays, dynamic includes, guest targeting
and synthetic profile assertions without provisioning a host. Vagrant uses
the explicit `default` guest and syncs the home tree before provisioning.
Only Vagrant uses SSH `accept-new` for the first connection. If a rebuilt
guest presents a changed key, verify the guest identity before updating
its known-hosts entry. Homelab hosts still require a known key up front.

Parse YAML vars/tasks:

```sh
ruby -ryaml -e 'ARGV.each { |p| YAML.load_file(p); puts p }' vars/*.yml tasks/*.yml
```

Check shell and Python helpers:

```sh
sh -n files/macos/defaults.sh
python3 -m py_compile files/codex/merge-config.py
```

Run a full syntax check when roles and collections are available:

```sh
ansible-playbook --syntax-check main.yml -i localhost, -c local
```

Run repo whitespace checks from the repo root:

```sh
git diff --check
```

## Post-Run Smoke Checks

On macOS:

```sh
zsh -lic 'command -v brew rg bat eza shellcheck tree watch colima docker'
zsh -lic 'command -v fnm node npm uv bun'
colima version 2>/dev/null || true
docker version 2>/dev/null || true
```

For merge-managed config:

```sh
test -f ~/.codex/config.toml && sed -n '1,160p' ~/.codex/config.toml
```

For shell startup:

```sh
zsh -lic 'echo $SHELL; command -v brew fnm uv bun'
```

Colgrep is installed with platform-specific Cargo features:

- macOS: `accelerate,coreml`
- Linux with detected NVIDIA runtime and `enable_nvidia=true`: `cuda`
- Linux without detected NVIDIA runtime: `openblas`
- Other platforms: Cargo defaults

Cargo checks the requested feature set during normal installation. Use
`-e refresh_colgrep=true` to force a reinstall. The Codex merger uses
`uv run` with a pinned TOML parser. First use may require downloads.

## Common Failure Modes

- Missing Galaxy role or collection: install `requirements.yml` or report the
  missing dependency explicitly.
- Homebrew path wrong in Vagrant or remote runs: use target facts/env, not
  controller `lookup("env")`, for target paths.
- Existing macOS app outside Homebrew: cask installs use
  `accept_external_apps` so pre-existing `/Applications/*.app` bundles do not
  fail a bootstrap run.
- Homebrew tap trust warnings: do not broadly trust third-party taps from the
  playbook. Remove obsolete taps when possible, or trust only the specific
  formula/cask you intentionally installed from that tap.
- Root-owned files in user home: check `become`, `become_user`, and
  `user_task_become`.
- Unsupported macOS cask: gate by OS version or architecture instead of letting
  one cask fail the whole cask task.
- Codex merge conflicts should be resolved locally. Avoid
  full-file symlinks for machine-local settings.
- Review comment churn: apply only feedback that fixes a real issue for this
  personal dotfiles workflow.

## Homelab SSH policy

The remote play and local Debian security tasks use `ansible-role-security`'s
`ssh` tasks with [vars/main.yml](vars/main.yml). They set port **666**, allow
only the login account and disable password and keyboard-interactive login.
Use root on standalone Proxmox hosts and a regular sudo user on Ubuntu.
The remote play leaves packages and home directory links alone.

Review [RBozydar's public keys](https://github.com/RBozydar.keys) before
applying. Each run adds missing keys to the login account, granting **root
access on Proxmox**. Existing keys, comments and restrictions stay in place.
Removing a key from GitHub does not revoke it on a host.

Run from `ansible-playbooks/` on the controller. Check that the SSH alias
uses the current port, the host fingerprint is trusted and key login works.
Allow TCP 666 from your management network and keep a session and console
access available. Refresh the role if needed, then preview and apply one host.

```sh
ansible-galaxy role install --force -p ./roles -r requirements.yml ansible-role-security
ansible-playbook -i homelab.yml ssh.yml --limit Prox-M720 --check --diff
ansible-playbook -i homelab.yml ssh.yml --limit Prox-M720
ssh -p 666 Prox-M720
```

Update the alias to `Port 666` after switching ports. Repeat with
`--limit Prox-B47`. For Ubuntu use `--limit ubuntu_vms --ask-become-pass`
or run each alias separately if the sudo passwords differ.

Check mode previews edits and hides key material. On apply the role validates
the SSH configuration and backs up the file when the authentication block
changes. Ansible reloads SSH after configuration changes and tests a new
key login on port 666 before continuing. If that fails, use the open session
or console to check the firewall and restore the previous settings. Validate
with `sshd -t` and reload with `systemctl reload ssh` as root.
