
#!/usr/bin/env bash

set -euo pipefail

# =========================================
# PostgreSQL Infrastructure Recovery
# =========================================

CONTAINER="postgres-hr"
IMAGE="postgres:17-alpine"
VOLUME="postgres-data"
NETWORK="hr-network"
DATABASE="hr_dev"
BACKUP_DIR="$HOME/db-backups"

# Always execute from the repository root
cd "$(dirname "${BASH_SOURCE[0]}")/.."

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

fail() {
    log "ERROR: $*"
    exit 1
}

database_ready() {
    docker compose exec -T postgres \
        psql -U postgres -d "$DATABASE" \
        -Atqc "SELECT 1" \
        >/dev/null 2>&1
}

log "========================================"
log "POSTGRESQL INFRASTRUCTURE RECOVERY"
log "========================================"

# -----------------------------------------
# 1. Validate Docker infrastructure
# -----------------------------------------

docker info >/dev/null 2>&1 \
    || fail "Docker daemon is unavailable"

docker volume inspect "$VOLUME" >/dev/null 2>&1 \
    || fail "Database volume does not exist"

docker network inspect "$NETWORK" >/dev/null 2>&1 \
    || fail "Database network does not exist"

docker compose config -q \
    || fail "Invalid Docker Compose configuration"

mkdir -p "$BACKUP_DIR"

log "Docker infrastructure validated"

# -----------------------------------------
# 2. Check database availability
# -----------------------------------------

if database_ready; then

    log "PostgreSQL is already operational"
    log "Container recovery is not required"

else

    log "PostgreSQL is unavailable"
    log "Attempting normal startup"

    if START_OUTPUT=$(docker compose up -d 2>&1); then

        log "Container startup successful"

    else

        echo "$START_OUTPUT"

        if [[ "$START_OUTPUT" != *"RWLayer"* ]] ||
           [[ "$START_OUTPUT" != *"unexpectedly nil"* ]]; then

            fail "Unexpected startup error. Manual investigation required"

        fi

        log "Known Docker RWLayer error detected"

        # ---------------------------------
        # 3. Validate image and volume
        # ---------------------------------

        if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
            docker pull "$IMAGE"
        fi

        RUNNING=$(docker ps -q --filter "volume=$VOLUME")

        [[ -z "$RUNNING" ]] \
            || fail "Database volume is in use by a running container"

        docker run --rm \
            --mount "type=volume,source=$VOLUME,target=/data,readonly" \
            --entrypoint sh \
            "$IMAGE" \
            -c 'test "$(cat /data/PG_VERSION)" = "17" &&
                test -d /data/base &&
                test -d /data/pg_wal' \
            || fail "PostgreSQL volume validation failed"

        log "PostgreSQL volume validated"

        # ---------------------------------
        # 4. Create physical backup
        # ---------------------------------

        BACKUP_FILE="postgres-data-$(date '+%Y%m%d-%H%M%S').tar.gz"

        log "Creating backup: $BACKUP_FILE"

        docker run --rm \
            --mount "type=volume,source=$VOLUME,target=/data,readonly" \
            --entrypoint tar \
            "$IMAGE" \
            -czf - -C /data . \
            > "$BACKUP_DIR/$BACKUP_FILE"

        gzip -t "$BACKUP_DIR/$BACKUP_FILE" \
            || fail "Backup integrity validation failed"

        log "Backup archive validated"

        # ---------------------------------
        # 5. Recreate damaged container
        # ---------------------------------

        log "Removing damaged container"

        docker rm "$CONTAINER"

        log "Recreating PostgreSQL container"

        docker compose up -d

    fi

fi

# -----------------------------------------
# 6. Wait for database availability
# -----------------------------------------

log "Waiting for PostgreSQL"

for attempt in $(seq 1 30); do

    if database_ready; then
        log "PostgreSQL is ready"
        break
    fi

    log "Connection attempt $attempt/30"
    sleep 2

done

database_ready \
    || fail "PostgreSQL did not become available"

# -----------------------------------------
# 7. Execute regression tests
# -----------------------------------------

log "Executing HR data regression tests"

docker compose exec -T postgres \
    psql -U postgres -d "$DATABASE" \
    -v ON_ERROR_STOP=1 \
    -f - \
    < database/tests/01_test_hr_data.sql

log "========================================"
log "DATABASE AVAILABLE AND VALIDATED"
log "========================================"

exit 0
