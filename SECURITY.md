# Security Policy

## Status

Inverter Monitor is beta software. The current release has **no authentication and no TLS** in the backend, the web UI or the bundled Mosquitto configuration, and is intended only for a trusted local network. These are known, documented limitations (see [Current limitations](README.md#current-limitations)), not vulnerabilities; please do not report them. Authentication, per-device broker credentials and TLS are being developed for Alpha on the `alpha` branch.

## Supported versions

Only the latest commit of the `alpha` branch and the latest `v0.1.0-beta.N` tag receive fixes.

## Reporting a vulnerability

Report vulnerabilities **privately** through GitHub: [Report a vulnerability](https://github.com/leonid-belyasnik/inverter-monitor/security/advisories/new). Do not open a public issue.

Please include the affected component (firmware, backend, client, infrastructure), the version or commit, and steps to reproduce. Remove real passwords, tokens and claim codes from what you send.

This is a one-person project; expect a first response within 14 days.
