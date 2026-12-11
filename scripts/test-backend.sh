#!/usr/bin/env bash
# Builds the backend and runs ctest against a throwaway PostgreSQL container.
# The container gets a random local port, so a PostgreSQL that is already
# running is not touched. Arguments are passed to ctest, for example:
#
#   scripts/test-backend.sh -R MigrationRunnerTest
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

container="inverter-monitor-test-db-$$"
password="test_password"

cleanup() {
	docker rm --force --volumes "$container" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker run --detach --name "$container" \
	--env POSTGRES_DB=inverter_test \
	--env POSTGRES_USER=inverter \
	--env POSTGRES_PASSWORD="$password" \
	--publish 127.0.0.1::5432 \
	postgres:17 >/dev/null

# Check over TCP: during initialization the server listens on its socket only.
ready=false
for _ in $(seq 60); do
	if docker exec "$container" pg_isready --quiet --host 127.0.0.1 --username inverter \
		--dbname inverter_test; then
		ready=true
		break
	fi
	sleep 1
done

if [ "$ready" != true ]; then
	echo "PostgreSQL did not become ready within 60 seconds:" >&2
	docker logs "$container" >&2
	exit 1
fi

port="$(docker port "$container" 5432/tcp)"

cmake -S . -B build -DBUILD_TESTING=ON
cmake --build build --parallel "$(nproc)"

# Other libpq settings from the shell must not redirect the tests elsewhere.
unset PGHOSTADDR PGSERVICE PGPASSFILE
PGHOST=127.0.0.1 PGPORT="${port##*:}" PGDATABASE=inverter_test PGUSER=inverter \
	PGPASSWORD="$password" \
	ctest --test-dir build --output-on-failure --no-tests=error "$@"
