#!/usr/bin/env bash
# Run ansible-lint only on the content that the given paths touch.
# A file inside a role widens to the whole role, so the role still gets its
# ansible-playbook syntax check. A lint, Ansible, or toolchain configuration
# change lints the whole repository. No paths also lints everything.
set -euo pipefail

declare -A targets=()
for path in "$@"; do
  case "$path" in
    .ansible-lint | ansible.cfg | collections/requirements.yaml | uv.lock)
      exec ansible-lint
      ;;
    roles/*/*)
      role=${path#roles/}
      targets["roles/${role%%/*}"]=1
      ;;
    *)
      targets["$path"]=1
      ;;
  esac
done

exec ansible-lint "${!targets[@]}"
