# NFS and Autofs Troubleshooting Lab

A reproducible RHEL 8/9 lab for deploying, validating, breaking, and troubleshooting NFS-backed automounts.

This repository demonstrates the layered approach used to diagnose a missing or inaccessible `/net/projects` path without making broad, speculative changes.

## Skills demonstrated

- NFS server and client administration
- Direct and indirect autofs maps
- Network, DNS, firewall, and RPC validation
- SELinux-aware file sharing
- Identity and permission analysis
- systemd service troubleshooting
- Evidence collection and failure-domain isolation
- Recovery validation and operational documentation

## Architecture

```mermaid
flowchart LR
    U["Lab user"] --> P["/net/projects/demo"]
    P --> A["autofs on client01"]
    A --> M["auto.projects map"]
    M --> N["NFS server: nfs01"]
    N --> X["/srv/nfs/projects/demo"]
```

| Node | Example address | Purpose |
|---|---|---|
| `nfs01.lab.example` | `192.0.2.10` | NFS server and exported project data |
| `client01.lab.example` | `192.0.2.20` | RHEL client running autofs |

`192.0.2.0/24` is documentation-only address space. Replace it with your isolated lab network.

## Repository structure

```text
nfs-autofs-lab/
├── README.md
├── LICENSE
├── SECURITY.md
├── configs/
│   ├── auto.master.d/projects.autofs
│   ├── auto.projects
│   └── exports.projects
├── docs/
│   ├── BUILD-GUIDE.md
│   ├── FAILURE-LABS.md
│   └── TROUBLESHOOTING-RUNBOOK.md
├── samples/
│   └── triage-sample.txt
└── scripts/
    └── nfs-autofs-triage.sh
```

## Quick start

Use two disposable RHEL 8/9 lab VMs. Follow [docs/BUILD-GUIDE.md](docs/BUILD-GUIDE.md), then validate from the client:

```bash
ls -la /net/projects/demo
findmnt -t nfs,nfs4
systemctl is-active autofs
```

Collect read-only diagnostic evidence with:

```bash
chmod 0755 scripts/nfs-autofs-triage.sh
sudo scripts/nfs-autofs-triage.sh /net/projects/demo nfs01.lab.example
```

The script does not restart services, mount filesystems, modify maps, or change firewall and SELinux settings.

## Troubleshooting model

```mermaid
flowchart TD
    S["Path access fails"] --> L{"Map resolves?"}
    L -- No --> C["Check master and indirect maps"]
    L -- Yes --> R{"Server resolves and responds?"}
    R -- No --> D["Check DNS, route, firewall, and RPC"]
    R -- Yes --> E{"Export permits client?"}
    E -- No --> P["Correct export and reload"]
    E -- Yes --> I["Check identity, permissions, SELinux, and stale state"]
```

## Safe validation

Run all failure exercises only from a console-accessible lab. Each exercise includes a rollback step. Do not use employer infrastructure, production exports, real internal names, or sensitive command output.

## Portfolio context

This project is part of [Annick Abisse's Linux Master Portfolio](https://github.com/ann1ckab1ss3). It reproduces general enterprise troubleshooting concepts with synthetic names, documentation addresses, and lab-generated data.

## License

MIT License.
