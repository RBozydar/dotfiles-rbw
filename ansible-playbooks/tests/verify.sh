#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export PYTHONPYCACHEPREFIX="${PYTHONPYCACHEPREFIX:-$(mktemp -d)}"
sh -n files/macos/defaults.sh
python3 -m py_compile files/link-home.py files/codex/merge-config.py files/claude/merge-settings.py
uv run --no-project --python '>=3.11' --with tomlkit==0.13.3 tests/test_helpers.py

ansible-playbook --syntax-check -i inventory.yml server.yml
ansible-playbook --syntax-check -i homelab.yml ssh.yml
ansible-playbook --syntax-check -i localhost, -c local main.yml
ansible-playbook --list-hosts -i default, --limit default -e bootstrap_target=default main.yml | grep -q '^      default$'
ansible-playbook --list-tasks -i localhost, --tags symlinks main.yml | grep -q 'Preflight all shared paths'

# Static imports make syntax checks inspect the dynamic, OS-specific includes too.
imports=$(mktemp)
trap 'rm -f "$imports"' EXIT
{
  printf '%s\n' '- hosts: fixture' '  gather_facts: false' '  tasks:'
  for task in arch.yml macos.yml ubuntu.yml initial.yml tasks/*.yml; do
    printf '    - import_tasks: "%s/%s"\n' "$PWD" "$task"
  done
} > "$imports"
ansible-playbook -i fixture, --syntax-check "$imports"

# Controller-only assertions with synthetic inputs. No connection or fact gathering.
check_profile() {
  ansible-playbook -i fixture, --check tests/profiles.yml \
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
