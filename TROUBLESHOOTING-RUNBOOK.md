# NFS and Autofs Troubleshooting Runbook

## Objective

Identify the failing layer behind an unavailable automounted path while avoiding destructive cleanup and unnecessary service changes.

## Inputs

- Exact client path that fails
- NFS server name
- One known-good client when available
- Approximate time the problem began
- Recent configuration, identity, firewall, DNS, or storage changes

## Diagnostic sequence

### 1. Confirm the symptom

```bash
namei -l /net/projects/demo
timeout 10 ls -la /net/projects/demo
findmnt -T /net/projects/demo
```

Distinguish “path does not exist,” “permission denied,” “access denied by server,” and a hung request.

### 2. Confirm autofs state and map inclusion

```bash
systemctl is-active autofs
systemctl status autofs --no-pager
automount -m
grep -Rns -- '/net/projects\|demo' /etc/auto.master /etc/auto.master.d /etc/auto.*
journalctl -u autofs --since '-30 minutes' --no-pager
```

Do not assume that a valid-looking map is included by the master map.

### 3. Validate name resolution and routing

```bash
getent hosts nfs01.lab.example
ip route get 192.0.2.10
```

Compare forward and reverse resolution when identity or export rules depend on hostnames.

### 4. Validate the NFS service path

```bash
timeout 5 bash -c '</dev/tcp/nfs01.lab.example/2049'
rpcinfo -p nfs01.lab.example
showmount -e nfs01.lab.example
```

`showmount` is useful for NFSv3/MOUNT visibility but is not authoritative for every NFSv4-only configuration. Confirm the actual server export configuration when possible.

### 5. Validate server exports

On the server:

```bash
systemctl is-active nfs-server
exportfs -v
ss -lntup | grep ':2049'
firewall-cmd --query-service=nfs
journalctl -u nfs-server --since '-30 minutes' --no-pager
```

Confirm the export path, authorized client network, options, and whether `exportfs -rav` was run after a change.

### 6. Validate identity, permissions, and SELinux

```bash
id <lab-user>
ls -ldn /srv/nfs/projects/demo
namei -om /srv/nfs/projects/demo
ls -Zd /srv/nfs/projects/demo
ausearch -m AVC -ts recent
```

NFS permissions ultimately use numeric UID/GID values. A successful identity lookup does not prove numeric alignment across server and client.

### 7. Check for stale or busy mounts

```bash
findmnt -t nfs,nfs4
mountpoint /net/projects/demo
fuser -vm /net/projects/demo
```

Do not force-unmount a busy production path without identifying consumers and following the applicable change process.

## Recovery options

Use only the recovery action that matches the evidence:

- Correct the missing or invalid map entry, then reload autofs.
- Correct DNS or routing outside autofs.
- Restore the required server firewall service.
- Correct the export path or authorized client network, then reload exports.
- Restore intended ownership, mode, or SELinux labeling.
- Restart a service only when evidence shows the service is unhealthy and the impact is understood.

## Validation

```bash
systemctl is-active autofs
timeout 10 ls -la /net/projects/demo
findmnt -T /net/projects/demo
stat /net/projects/demo/README.txt
```

Then validate with the affected user, confirm expected read/write behavior, review recent logs, and test persistence after a planned reboot when appropriate.

## Escalation package

Provide:

- Exact failing path and timestamp
- Client and server roles
- Triage-script output after sanitization
- Relevant autofs and NFS journal excerpts
- Map entry and export entry with sensitive values removed
- Known-good comparison
- Recent changes and recovery actions already attempted
