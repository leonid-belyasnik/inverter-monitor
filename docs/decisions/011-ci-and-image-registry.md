# ADR 011: CI System and Image Registry

## Status

Accepted (CI system and image registry). The release versioning part of this decision is added by the versioning and release workflow task.

## Context

The project had two CI definitions:

* GitHub Actions (`.github/workflows/ci.yml`) built the backend, ran the tests against PostgreSQL, and linted and built the UI.
* GitLab CI (`.gitlab-ci.yml`) ran the same checks and was the only place that published the multi-arch (amd64/arm64) backend and UI images, to the GitLab registry, on tags.

The project is developed on GitHub as open source. Alpha adds firmware, Qt client and image jobs; with two CI systems each of them would have to be written and kept working twice, and the published images would live on a different platform from the code and the issues.

## Decision

GitHub Actions is the only CI system, and the GitHub Container Registry (GHCR) is the image registry.

* `.github/workflows/ci.yml` keeps building and testing on pushes and pull requests.
* `.github/workflows/images.yml` runs on version tags (`v*`). It builds the backend image (`runtime` target of the root `Dockerfile`) and the UI image (`ui/Dockerfile`) for `linux/amd64` and `linux/arm64` and publishes them as:
  * `ghcr.io/leonid-belyasnik/inverter-monitor`
  * `ghcr.io/leonid-belyasnik/inverter-monitor/ui`
* Each image is tagged with the Git tag as is (for example `v0.1.0-beta.4`) and with the short commit SHA, as the GitLab pipeline did. There is no `latest` tag.
* The workflow logs in to GHCR with the workflow's `GITHUB_TOKEN` (`packages: write`); no registry credentials are stored as repository secrets.
* Build provenance and SBOM attestations are not attached, as in the GitLab pipeline, so the package page lists only the two platform images.
* The packages are public, so a server can pull them without credentials.
* `.gitlab-ci.yml` is removed.

## Consequences

### Positive

* One CI definition to extend for firmware, Qt client and deployment jobs.
* Code, issues, CI results and images are on one platform.
* No long-lived registry credentials.
* Anyone can pull a released image.

### Negative

* Images for tags created before this decision exist only in the GitLab registry; Beta tags on `main` do not contain the image workflow and publish nothing to GHCR.
* arm64 images are built under QEMU emulation on an amd64 runner, which is slow for the C++ build. Native arm64 runners are the fallback if the build time becomes a problem.
* The project depends on GitHub for CI, the registry and issue tracking.

## Alternatives Considered

### Keep GitLab CI

Rejected: development, review and issues are on GitHub; GitLab would only run pipelines and keep a second copy of the configuration.

### Run both CI systems

Rejected: every new job would be written twice and the two definitions would drift.

### Docker Hub

Rejected: it needs a separate account and a stored access token, and has pull rate limits for anonymous users; GHCR uses the repository's own permissions.
