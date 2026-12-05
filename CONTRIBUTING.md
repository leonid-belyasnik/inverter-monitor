# Contributing

Inverter Monitor is part of HomePowerGuard. Alpha development is in progress on the `alpha` branch; `main` holds the Beta release line.

Project rules for code changes, error handling, tests and documentation are in [AGENTS.md](AGENTS.md). Build, test and formatting instructions are in [docs/development.md](docs/development.md).

## Workflow

1. Every change starts from a GitHub issue. Open one with the matching form (feature, bug, spike, test, refactor, documentation). A task that needs more than one pull request is split or becomes a parent issue with sub-issues.
2. An issue is **Ready** when its acceptance criteria are clear and every issue it is blocked by is closed.
3. Create a branch from `alpha`: `feature/<name>`, `fix/<name>`, `refactor/<name>`, `docs/<name>`, `spike/<name>`, `ci/<name>` or `chore/<name>`.
4. Open a pull request into `alpha` and reference the issue with a closing keyword (`Closes #123`). Fill in the checklist of the pull request template.
5. Pull requests are squash-merged by default, so `alpha` gets one commit per issue. A pull request whose commits are an intentional, reviewed sequence may be rebased instead.
6. Only the maintainer merges.

Security vulnerabilities are reported privately, see [SECURITY.md](SECURITY.md).

## Definition of Done

### All components

1. The acceptance criteria of the issue are met; deviations are written in the issue.
2. The pull request contains one logical change, references the issue with a closing keyword, and CI is green.
3. The tests required by the issue exist and pass; no test was changed only to make it pass.
4. Documentation reflects the change (README, `docs/`, an ADR if a decision was made). Outdated text is removed.
5. No secrets in the diff; `git diff --check` is clean.
6. New dependencies were approved and their licences recorded in the pull request.

### Per component

| Component | Additional criteria |
|---|---|
| Firmware | `pio run` builds without warnings in `src/`; native tests pass; behaviour checked on hardware when the issue is labelled `hardware-required`, with an entry in the hardware verification log; the firmware version is visible on the device |
| Backend | `ctest` passes locally and in CI against PostgreSQL; migrations are forward-only and appended; API and protocol documentation updated for contract changes; isolation tests updated for new routes |
| Qt Client | Core logic in C++ with Qt Test coverage; no HTTP, JSON or business rules in QML; builds on Windows (and Android when platform-relevant); screenshots updated if the UI changed visibly |
| Infrastructure | The change is in the repository (Compose files, configuration, scripts), not only on a server; secrets stay outside Git; deployment guide updated; a rollback path is described |
| Documentation | Facts are checked against code or the hardware verification log; "verified" is used only with evidence |
| Spike | The result is an ADR or decision note linked from the issue; follow-up issues are created; prototype code is not merged unless reviewed as production code |
