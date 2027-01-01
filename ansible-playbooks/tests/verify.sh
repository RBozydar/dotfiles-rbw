#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export PYTHONPYCACHEPREFIX="${PYTHONPYCACHEPREFIX:-$(mktemp -d)}"
sh -n bootstrap.sh
sh -n files/macos/defaults.sh
python3 -m py_compile files/link-home.py files/codex/merge-config.py
uv run --no-project --python '>=3.11' --with tomlkit==0.13.3 tests/test_helpers.py

ansible-playbook --syntax-check -i inventory.yml server.yml
ansible-playbook --syntax-check -i homelab.yml ssh.yml
# Catch accidentally importing only ssh_auth and skipping the role's port task.
ansible-playbook --list-tasks -i homelab.yml ssh.yml | grep -q 'Update SSH configuration to be more secure'
ansible-playbook --syntax-check -i localhost, -c local main.yml
ansible-playbook --list-hosts -i default, --limit default -e bootstrap_target=default main.yml | grep -q '^      default$'
ansible-playbook --list-tasks -i localhost, --tags symlinks main.yml | grep -q 'Preflight all shared paths'
ansible-playbook --list-tasks -i localhost, --tags rust main.yml | grep -q "Launch the Apple installer"

# Static imports make syntax checks inspect the dynamic, OS-specific includes too.
scratch=$(mktemp)
trap 'rm -f "$scratch"' EXIT
{
  printf '%s\n' '- hosts: fixture' '  gather_facts: false' '  tasks:'
  for task in arch.yml macos.yml ubuntu.yml initial.yml tasks/*.yml; do
    printf '    - import_tasks: "%s/%s"\n' "$PWD" "$task"
  done
} > "$scratch"
ansible-playbook -i fixture, --syntax-check "$scratch"

# Synthetic inputs and local read-only link planning. No fact gathering.
check_profile() {
  ansible-playbook -i fixture, --check tests/profiles.yml -e "repo_root=$(dirname "$PWD")" \
    -e '{"has_nvidia_gpu":false,"target_system":"Linux","target_architecture":"x86_64","user_home":"/fixture"}' "$@"
}
ansible-playbook --syntax-check -i localhost, -c local main.yml -e @vars/workstation.yml
check_profile
check_profile -e @vars/workstation.yml
check_profile -e @vars/workstation.yml -e '{"has_nvidia_gpu":true}'
for profile in macos-work macos-private; do
  ansible-playbook --syntax-check -i localhost, -c local main.yml -e "@vars/$profile.yml"
  check_profile -e "@vars/$profile.yml" -e '{"target_system":"Darwin","target_architecture":"arm64","target_distribution_version":"15.4"}'
done

ansible-playbook -i fixture, --check tests/servers.yml -e '{"pve":false,"account":"user"}'
ansible-playbook -i fixture, --check tests/servers.yml -e '{"pve":true,"account":"root"}'
for invalid in '{"pve":false,"account":"root"}' '{"pve":true,"account":"user"}' '{"pve":true,"account":"root","enable_gui":true}'; do
  if ansible-playbook -i fixture, --check tests/servers.yml -e "$invalid" > "$scratch" 2>&1; then
    echo "Unexpectedly accepted server profile $invalid" >&2
    exit 1
  fi
  grep -q 'Run as the target user' "$scratch" || { cat "$scratch"; exit 1; }
done
