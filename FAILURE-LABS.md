# Failure-Injection Labs

Use disposable VMs with console access. Perform one failure at a time, predict the evidence you expect, run the triage script, and roll back before continuing.

## Lab 1: Incorrect autofs key

Change `demo` to `demo-broken` in `/etc/auto.projects`, then reload autofs:

```bash
sudo systemctl reload autofs
ls /net/projects/demo
```

Expected evidence: the master map exists, but the requested indirect key does not resolve.

Rollback:

```bash
sudo cp configs/auto.projects /etc/auto.projects
sudo systemctl reload autofs
```

## Lab 2: Wrong export path

Change the server path for `demo` to `/srv/nfs/projects/missing` and reload autofs.

Expected evidence: DNS and port checks succeed, but the mount request fails because the export path is invalid.

Rollback by reinstalling the original map and reloading autofs.

## Lab 3: NFS blocked by the server firewall

From the server console:

```bash
sudo firewall-cmd --remove-service=nfs
```

Expire the client mount and retry the path after it is no longer busy.

Expected evidence: name resolution succeeds, but TCP port 2049 is unreachable.

Rollback:

```bash
sudo firewall-cmd --add-service=nfs
```

The command above changes runtime configuration only. The permanent rule created during the build remains intact.

## Lab 4: Export does not authorize the client subnet

Change the allowed subnet in `/etc/exports.d/projects.exports` to a different lab subnet, then run:

```bash
sudo exportfs -rav
```

Expected evidence: the server responds, but the client receives an access-denied error.

Rollback by reinstalling `configs/exports.projects` and reloading exports.

## Lab 5: Numeric identity mismatch

Create a file on the server with a UID that does not exist on the client.

Expected evidence: the mount succeeds, but ownership appears as an unexpected numeric value or access is denied.

Rollback by correcting ownership to the intended lab UID/GID. Do not make the directory world-writable.

## Lab 6: Autofs service stopped

```bash
sudo systemctl stop autofs
```

Expected evidence: map files remain present, but the autofs service is inactive and the path does not trigger a mount.

Rollback:

```bash
sudo systemctl start autofs
```
