## Summary
<!-- What changes and why. One logical change per PR. -->

Closes #

## Component
- [ ] Firmware
- [ ] Backend
- [ ] Qt Client
- [ ] Infrastructure
- [ ] Documentation

## How it was tested
- [ ] Unit tests added/updated
- [ ] Integration tests (PostgreSQL / Mosquitto) pass
- [ ] Hardware test performed (recorded in the hardware verification log)
- [ ] Manual check (describe):

## Contracts and data
- [ ] No change to MQTT / REST / WebSocket / DB schema
- [ ] Contract changed → protocol spec, API docs or migration updated in this PR
- [ ] New route or subscription → isolation test added (user/device ownership)

## Safety checklist
- [ ] No secrets in code, logs, test fixtures or screenshots
- [ ] Firmware still uses Modbus function 0x03 only (no inverter writes)
- [ ] Missing values are not replaced with zero/false
- [ ] Unverified registers are not presented as verified

## Housekeeping
- [ ] `git diff --check` clean; formatting-only changes kept separate
- [ ] Documentation updated (README / docs / ADR) where behaviour changed
- [ ] New dependency? Listed here with reason and licence:
