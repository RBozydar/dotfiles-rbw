#!/bin/sh
# Run from a trusted checkout. Forward all playbook options unchanged.
set -eu
cd "$(dirname "$0")"

case "$(uname -s)" in
    Darwin) platform=macos ;;
    Linux)
        # shellcheck source=/dev/null
        . /etc/os-release
        case "$ID" in
            debian|ubuntu|arch|cachyos) platform=$ID ;;
            *) echo "Unsupported Linux distribution: $ID" >&2; exit 1 ;;
        esac ;;
    *) echo "Unsupported platform" >&2; exit 1 ;;
esac

admin=sudo
if [ "$platform" = debian ] && [ -x /usr/bin/pveversion ]; then
    if [ "$(id -u)" != 0 ]; then
        echo "Run locally as root on Proxmox VE." >&2
        exit 1
    fi
    admin=
elif [ "$(id -u)" = 0 ]; then
    echo "Run as your normal account. Only Proxmox VE uses root." >&2
    exit 1
fi

if [ "$platform" = debian ]; then
    # Stay on Debian packages on hypervisors. No language managers or curl installers.
    if ! command -v ansible-playbook >/dev/null || ! command -v git >/dev/null ||
        [ ! -s /etc/ssl/certs/ca-certificates.crt ] || ! /usr/bin/python3 -c 'import apt' 2>/dev/null; then
        $admin apt-get update
        $admin apt-get install -y --no-install-recommends --no-remove --no-upgrade ansible-core ca-certificates git python3-apt
    fi
    ansible-galaxy role install -r requirements.yml -p ./roles ansible-role-security
else
    if ! command -v curl >/dev/null || ! command -v git >/dev/null; then
        case "$platform" in
            ubuntu) sudo apt-get update; sudo apt-get install -y curl git ;;
            arch|cachyos) sudo pacman -S --needed curl git ;;
        esac
    fi

    # An unmanaged uv and Python can run Ansible before Apple provides Git or Python.
    runtime="$HOME/.local/share/dotfiles-rbw/bootstrap"
    if ! command -v uv >/dev/null; then
        PATH="$HOME/.local/bin:$PATH"
        if ! command -v uv >/dev/null; then
            mkdir -p "$runtime"
            curl --proto '=https' -fsSL https://astral.sh/uv/install.sh -o "$runtime/uv-install.sh"
            UV_UNMANAGED_INSTALL="$HOME/.local/bin" sh "$runtime/uv-install.sh"
        fi
    fi
    if [ ! -x "$runtime/venv/bin/python" ]; then
        uv venv --managed-python --python 3.13 "$runtime/venv"
    fi
    uv pip install --python "$runtime/venv/bin/python" ansible-core==2.22.1
    PATH="$runtime/venv/bin:$PATH"
    if [ "$platform" = macos ]; then
        # The Mac play needs collections only. The Linux security role requires Git.
        ansible-galaxy collection install -r requirements.yml
    else
        ansible-galaxy install -r requirements.yml
    fi
fi

exec ansible-playbook main.yml "$@"
