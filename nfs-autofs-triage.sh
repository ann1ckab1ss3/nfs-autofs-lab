#!/usr/bin/env bash

# Read-only evidence collector for an NFS path managed by autofs.

set -uo pipefail

PATH_TO_CHECK="${1:-/net/projects/demo}"
NFS_SERVER="${2:-nfs01.lab.example}"

section() { printf '\n## %s\n' "$1"; }
run() {
  printf '$'
  printf ' %q' "$@"
  printf '\n'
  timeout 12 "$@" 2>&1 || printf '[command exited %d]\n' "$?"
}

printf 'NFS/autofs triage report\n'
printf 'Generated: %s\n' "$(date -u +%FT%TZ)"
printf 'Host: %s\n' "$(hostname -f 2>/dev/null || hostname)"
printf 'Path: %s\n' "$PATH_TO_CHECK"
printf 'Server: %s\n' "$NFS_SERVER"

section "Host and identity"
run uname -r
run id

section "Path state"
command -v namei >/dev/null 2>&1 && run namei -l "$PATH_TO_CHECK"
run findmnt -T "$PATH_TO_CHECK"
run mountpoint "$PATH_TO_CHECK"
run ls -ld "$PATH_TO_CHECK"

section "Autofs service"
run systemctl is-active autofs
run systemctl status autofs --no-pager -l
command -v automount >/dev/null 2>&1 && run automount -m
run journalctl -u autofs --since "-30 minutes" --no-pager -n 100

section "Configured maps"
for file in /etc/auto.master /etc/auto.master.d/*.autofs /etc/auto.*; do
  [[ -f "$file" ]] || continue
  printf '\n### %s\n' "$file"
  grep -Ev '^[[:space:]]*(#|$)' "$file" 2>/dev/null || true
done

section "Name resolution and route"
run getent hosts "$NFS_SERVER"
if command -v getent >/dev/null 2>&1; then
  server_ip=$(getent ahostsv4 "$NFS_SERVER" 2>/dev/null | awk 'NR==1 {print $1}')
  [[ -n "${server_ip:-}" ]] && run ip route get "$server_ip"
fi

section "NFS reachability"
if timeout 5 bash -c "</dev/tcp/$NFS_SERVER/2049" 2>/dev/null; then
  printf 'TCP/2049: reachable\n'
else
  printf 'TCP/2049: not confirmed\n'
fi
command -v rpcinfo >/dev/null 2>&1 && run rpcinfo -p "$NFS_SERVER"
command -v showmount >/dev/null 2>&1 && run showmount -e "$NFS_SERVER"

section "Active NFS mounts"
run findmnt -t nfs,nfs4

section "Recent kernel messages"
run journalctl -k --since "-30 minutes" --no-pager -n 100

section "Interpretation reminders"
cat <<'EOF'
- A missing indirect-map key is different from an unreachable NFS server.
- Successful DNS does not prove TCP/2049 or export authorization.
- showmount output is not authoritative for every NFSv4-only design.
- A mounted path with access denied usually requires identity, mode, ACL, or SELinux analysis.
- Review and sanitize this report before publishing or sharing externally.
EOF
