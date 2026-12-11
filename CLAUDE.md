# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Project rules (change scope, error handling, git workflow, documentation) live in `AGENTS.md` and apply here:

@AGENTS.md

## Repository layout

Inverter Monitor (part of HomePowerGuard) collects inverter telemetry over MQTT, stores it in PostgreSQL, and serves it via REST, WebSocket and a read-only React UI. It is beta: no auth/TLS anywhere, read-only API.

- `domain/`, `database/`, `backend/{protocol,mqtt,application,api}` — C++20 backend (CMake, Boost.JSON/Beast/Asio, libmosquitto, libpq)
- `simulator/` — C++ MQTT test publisher (default device `simulator-001`, 5 s interval)
- `ui/` — React + TypeScript + Vite; served by nginx in production
- `firmware/esp32-relay/` — PlatformIO/Arduino ESP32-S3 firmware reading a Deye inverter over Modbus RTU
- `docs/` — architecture, API, configuration, deployment, ADRs in `docs/decisions/`

The project is developed and built on Ubuntu 24.04 (the Windows checkout has no configured `build/` directory; the C++ deps are Linux packages).

## Commands

Backend (Ubuntu; deps: `libpq-dev libboost-json-dev libmosquitto-dev libgtest-dev`):

```bash
cp .env.example .env                       # first time; edit placeholders
docker compose up -d mqtt postgres         # Mosquitto :1883, PostgreSQL :5432
cmake -S . -B build -DBUILD_TESTING=ON     # only if build/ is not configured yet
cmake --build build                        # prefer the existing build dir; don't add new ones
scripts/test-backend.sh                                             # build + all tests, throwaway PostgreSQL in Docker
ctest --test-dir build --output-on-failure
ctest --test-dir build -R TelemetryParserTest --output-on-failure   # single test
docker compose --profile test run --rm test                         # tests in container
```

`MeasurementRepositoryTest`, `MigrationRunnerTest` and `ApiRoutesTest` need a real PostgreSQL reachable through libpq `PG*` variables (`PGHOST`, `PGPORT`, `PGDATABASE`, `PGUSER`, `PGPASSWORD`/`PGPASSFILE`). Migration tests create and drop their own schema per test. Pure-logic tests (parser, adapter, router, error classification) need no services.

Runtime: `build/backend/inverter-monitor` (reads `PG*` and `MQTT_HOST/PORT/USERNAME/PASSWORD`; REST on fixed port 8080, WebSocket on 8081) and the simulator `build/simulator/gateway-simulator` (`MQTT_HOST`, `MQTT_PORT`, `DEVICE_ID`; no credentials support).

UI (`ui/`, Node 24):

```bash
npm ci
npm run dev -- --host 0.0.0.0   # Vite proxies /api -> :8080 and /ws -> :8081
npm run lint
npm run build                    # tsc -b && vite build
```

The UI device ID is fixed at build time in `ui/src/deviceConfig.ts`.

Firmware: copy `firmware/esp32-relay/include/secrets.example.h` to `secrets.h` (gitignored; build fails without it), then build with PlatformIO from `firmware/esp32-relay/`.

CI: GitHub Actions only (ADR 011). `.github/workflows/ci.yml` builds the backend, runs ctest against a `postgres:17` service, and lints and builds the UI on pushes and PRs to `main`/`alpha`. It also scans the full git history for secrets with gitleaks (job `Secret scan`). `.github/workflows/images.yml` publishes multi-arch (amd64/arm64) backend and UI images to GHCR on `v*` tags.

## Architecture

Ingestion path (synchronous, on the MQTT client thread):

`mqtt::MqttClient` → `mqtt::TelemetryAdapter` (extracts `deviceId` from topic `v1/devices/{deviceId}/telemetry`) → `protocol::TelemetryParser` (validates `schema_version` 1 JSON) → `application::IngestedMeasurement` → `application::TelemetryIngestionService` → `database::MeasurementRepository` (INSERT) → **only after a successful insert** → `api::WebSocketServer::publish`.

- The WebSocket server runs its own Boost.Asio `io_context` thread; publishes are posted onto it. It never subscribes to MQTT directly. Clients send `{"type":"subscribe","device_id":"..."}` and get `subscribed` confirmation, then live measurements; there is no initial snapshot (UI merges REST history and WS by `measured_at`).
- REST (`HttpRouter`/`ApiRoutes` → `MeasurementQueryService` → repository): `GET /api/v1/health`, `GET /api/v1/devices/{deviceId}/measurements?limit=N`. Contracts in `docs/api.md`.
- Layer boundaries to preserve: `domain/` has no infrastructure/protocol knowledge; parsing stays in `protocol/`/`mqtt/`; SQL only in `database/`; WebSocket session state only in `api/`. Device ID must flow through ingestion, storage and delivery.
- Optional measurement fields (`pvPower`, `gridPower`, `loadPower`, `gridVoltage`, `gridRelayOn`) are `std::optional` and stored as SQL `NULL` when absent — never coerce to 0/false. `battery_power_w`, `battery_soc_pct`, `measured_at` are required; a bad present field rejects the whole message.

Database schema migrations (`database/Migrations.cpp`, run by `MigrationRunner` at startup before any port opens):

- Append new versions at the end; never edit or renumber an applied migration. Forward-only.
- Each migration runs in its own transaction with an advisory lock — SQL must not contain `BEGIN`/`COMMIT` or non-transactional statements (e.g. `CREATE INDEX CONCURRENTLY`).
- Startup fails on unknown (newer) versions or gaps. Startup retries connect+migrate on transient errors with a 60 s deadline; classification in `database/ErrorClassification.*` uses SQLSTATE/libpq status only, never message text.
- `PostgresConnection` serializes single calls, not transactions.

## Branches

Alpha development happens on the long-lived `alpha` branch (the default branch until Alpha 1 is released); `main` stays the stable Beta line (tags `v0.1.0-beta.N`). Work goes on short branches (`feature/`, `fix/`, `refactor/`, `docs/`, `spike/`, `ci/`, `chore/` + short name) cut from `alpha`, merged into `alpha` through a squash-merged PR that references its issue (`Closes #N`). At Alpha 1, `alpha` is merged into `main`. Do not commit directly to `alpha` or `main`.

## Conventions

- `.clang-format`: LLVM-based, tabs (width 4), 100 columns, braces on next line for classes/functions. Keep whole-file/project formatting in separate commits from functional changes.
- Update the relevant `docs/` file when an API, protocol, migration rule or workflow changes; `docs/` is expected to match the code.
- Firmware register addresses for PV/grid/load power are not yet hardware-verified; `docs/references/deye-single-phase-modbus.md` is a secondary (translated) reference.
