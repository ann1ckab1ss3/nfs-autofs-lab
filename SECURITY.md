# Security Policy

- Run this lab only on disposable or recoverable systems.
- Use console access before altering routes, firewall rules, exports, or automount configuration.
- Never publish unsanitized triage output from production.
- Triage output can expose hostnames, usernames, UIDs, addresses, mount points, maps, exports, interface information, and service logs.
- Do not place credentials, secrets, private keys, or tokens in autofs maps or this repository.
- Do not use world-writable permissions to bypass identity or authorization problems.
- Preserve SELinux enforcement and correct labels or policy rather than disabling the control.
