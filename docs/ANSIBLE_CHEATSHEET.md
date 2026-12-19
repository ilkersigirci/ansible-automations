# Ansible Cheatsheet

Fast command reference for running this repo from the control node.

## Prerequisites

Make sure SSH works to the target host with the user expected by inventory.
For normal managed hosts that is usually `ilker`; for LXC bootstrap it is root:

```bash
ssh-copy-id ilker@192.168.2.X
ssh-copy-id root@192.168.2.X
```

Install the pinned toolchain and Galaxy collections:

```bash
uv sync --frozen
uv run ansible-galaxy collection install -r collections/requirements.yaml
```

## Inventory Checks

Ping every host:

```bash
uv run ansible all -m ping
```

Ping one group:

```bash
uv run ansible homeserver -m ping
```

List hosts in a group:

```bash
uv run ansible homeserver --list-hosts
```

## Playbook Checks

Syntax-check a playbook:

```bash
uv run ansible-playbook playbooks/setup_debian.yml --syntax-check
```

Dry-run a playbook:

```bash
uv run ansible-playbook playbooks/setup_debian.yml --check --diff
```

Limit a run to one host:

```bash
uv run ansible-playbook playbooks/setup_debian.yml --limit coding
```

## Root-Level Access (Become)

Prompt for the `become` password when a command needs root privileges:

```bash
uv run ansible-playbook playbooks/setup_debian.yml -K
uv run ansible all -m apt -a "name=curl state=present" -b -K
```

`-K` is short for `--ask-become-pass`.

## Common Playbooks

Bootstrap Debian LXCs and Raspberry Pis:

```bash
uv run ansible-playbook playbooks/setup_debian.yml
```

Apply only the locale settings from the bootstrap playbook:

```bash
uv run ansible-playbook playbooks/setup_debian.yml --tags locale
```

Update packages and reboot when needed:

```bash
uv run ansible-playbook playbooks/apt_update_reboot.yml
```

Install Nerd Fonts on development devices:

```bash
uv run ansible-playbook playbooks/font.yml
```

### Camera time

Enable the time server in [inventory](../inventory/hosts.yaml) and list its
allowed camera addresses in [host variables](../inventory/host_vars/).
Installing Chrony replaces Debian's existing time daemon. Use the server's
inventory name and add `--check --diff` to preview changes.

```bash
uv run ansible-playbook playbooks/camera_ntp.yml --limit '<time-server>'
```

After [configuring the cameras](https://github.com/ilkersigirci/homeserver-docker/blob/main/docs/frigate/README.md#camera-time),
run `sudo chronyc -n clients` on the server to check for recent requests
from each camera.

#### Camera clock troubleshooting

After a power cut, cameras automatically retry their local NTP server.
A server with a battery-backed clock can resume serving time without
internet. If it loses the date while unplugged, check the battery.
Without a battery-backed clock, the server needs an upstream sync first.

- **One camera disagrees with Frigate History.** Check the client list above
  for a recent request from that camera. If none appears, verify its NTP
  server address and the allow list. If the offset is a whole number of
  hours, check the camera's time zone and daylight saving settings.
- **All clocks agree but show the wrong time.** The server and cameras can
  drift together while offline. Restore the server's access to its upstream
  NTP sources. Look for `^*` in `chronyc sources` and confirm the correction
  with `chronyc tracking`. The cameras need only LAN access.

### Application deployments

For application deployments, run `~/docker/ansible/run deploy.yml --limit titan`
on the control node. See the [homeserver deployment runbook](https://github.com/ilkersigirci/homeserver-docker/blob/main/docs/RUNNING.md#deploy-from-coding).

## Ad-Hoc Commands

Check disk usage:

```bash
uv run ansible all -a "df -h"
```

Check memory:

```bash
uv run ansible all -a "free -m"
```

Run a simple command. Without `-m`, Ansible uses the `command` module:

```bash
uv run ansible coding -a "docker compose version"
```

Use the `shell` module only when shell features such as `&&`, pipes, redirects,
or variable expansion are needed:

```bash
uv run ansible coding -m ansible.builtin.shell -a "echo $HOME && uptime"
```

Reboot one host:

```bash
uv run ansible coding -b -m ansible.builtin.reboot
```

## SSH Agent Forwarding

`ansible.cfg` enables SSH agent forwarding by default:

```ini
[ssh_connection]
ssh_args = -o ForwardAgent=yes -o ControlMaster=auto -o ControlPersist=60s
```

If using the `rbw` SSH agent, point `SSH_AUTH_SOCK` at its socket:

```bash
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/rbw/ssh-agent-socket"
```

## Local Validation

For quick feedback on one playbook or role, pass its path directly. Pass the
role directory, not a file inside it: ansible-lint runs the
`ansible-playbook --syntax-check` pass only for playbooks and roles, so a lone
task file skips checks such as unknown-module detection.

```bash
uv run ansible-lint playbooks/setup_debian.yml
uv run ansible-lint roles/common
```

Run `uv run ansible-lint` for the whole repository. The pre-commit hook
(`scripts/ansible-lint-changed.sh`) lints only the playbooks, inventory files,
and roles in the selection, and widens a file inside a role to its whole role.
Changes to `.ansible-lint`, `ansible.cfg`, `collections/requirements.yaml`, or
`uv.lock` run the full check. Lint uses local schemas and collections. After
changing collection requirements, rerun the Galaxy install command under
[Prerequisites](#prerequisites).

Run the git hooks for changed files with prek, a faster drop-in replacement
for pre-commit that reads the same `.pre-commit-config.yaml`:

```bash
uv run prek run --files README.md AGENTS.md docs/ARCHITECTURE.md docs/ANSIBLE_CHEATSHEET.md
```

Run all hooks:

```bash
uv run prek run --all-files
```
