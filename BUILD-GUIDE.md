# Build Guide

## Prerequisites

- Two disposable RHEL 8/9 VMs on an isolated network
- Console access to both systems
- Working name resolution or temporary `/etc/hosts` entries
- A normal lab user with the same numeric UID on both systems for permission testing
- Administrative privileges

Example nodes:

```text
192.0.2.10  nfs01.lab.example nfs01
192.0.2.20  client01.lab.example client01
```

Replace these documentation addresses with your actual lab addresses.

## 1. Configure the NFS server

On `nfs01`:

```bash
sudo dnf install -y nfs-utils policycoreutils-python-utils
sudo mkdir -p /srv/nfs/projects/{demo,shared}
sudo groupadd -f labprojects
sudo chown -R root:labprojects /srv/nfs/projects
sudo chmod 2775 /srv/nfs/projects/demo
sudo chmod 2755 /srv/nfs/projects/shared
printf 'Generated in the NFS/autofs lab.\n' | sudo tee /srv/nfs/projects/demo/README.txt
```

Install the repository export example:

```bash
sudo install -o root -g root -m 0644 configs/exports.projects /etc/exports.d/projects.exports
```

When SELinux is enforcing, label the exported content for read/write NFS sharing:

```bash
sudo semanage fcontext -a -t public_content_rw_t '/srv/nfs/projects(/.*)?'
sudo restorecon -Rv /srv/nfs/projects
```

Start NFS and permit it through firewalld:

```bash
sudo systemctl enable --now nfs-server
sudo firewall-cmd --permanent --add-service=nfs
sudo firewall-cmd --reload
sudo exportfs -rav
```

Validate:

```bash
systemctl is-active nfs-server
sudo exportfs -v
sudo ss -lntup | grep ':2049'
ls -Zd /srv/nfs/projects /srv/nfs/projects/demo
```

## 2. Configure the autofs client

On `client01`:

```bash
sudo dnf install -y autofs nfs-utils
sudo install -d -o root -g root -m 0755 /etc/auto.master.d
sudo install -o root -g root -m 0644 configs/auto.master.d/projects.autofs /etc/auto.master.d/projects.autofs
sudo install -o root -g root -m 0644 configs/auto.projects /etc/auto.projects
sudo systemctl enable --now autofs
```

Confirm that autofs can parse the maps before testing the path:

```bash
sudo automount -m
systemctl status autofs --no-pager
```

Trigger and validate the indirect mount:

```bash
ls -la /net/projects/demo
cat /net/projects/demo/README.txt
findmnt /net/projects/demo
mountpoint /net/projects/demo
```

The parent path can appear empty until a valid key is accessed. This is expected behavior for an indirect map unless browse mode is enabled.

## 3. Validate write access

As a lab user whose UID/GID is intentionally aligned across both systems:

```bash
id
touch /net/projects/demo/client01-write-test
ls -ln /net/projects/demo/client01-write-test
rm -f /net/projects/demo/client01-write-test
```

Do not solve numeric identity mismatches with world-writable permissions. Correct the lab identity design instead.

## 4. Capture portfolio evidence

Capture only synthetic lab output:

```bash
scripts/nfs-autofs-triage.sh /net/projects/demo nfs01.lab.example | tee triage-evidence.txt
```

Review the file for hostnames, addresses, usernames, interface names, and mount information before publishing it.
