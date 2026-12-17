
#!/usr/bin/env bash

set -Eeuo pipefail

# ==========================================
# FLYWAY DATABASE MIGRATION RUNNER
# ==========================================

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

FLYWAY_IMAGE="redgate/flyway:11.20.3"
DOCKER_NETWORK="hr-network"
DB_HOST="postgres-hr"
DB_PORT="5432"

DATABASE="${1:-}"
COMMAND="${2:-}"

MIGRATIONS_DIR="$ROOT_DIR/database/migrations"
CONFIG_FILE="$ROOT_DIR/database/flyway/flyway.conf"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

fail() {
    log "ERROR: $*"
    exit 1
}

# ==========================================
# ARGUMENT VALIDATION
# ==========================================

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 <database> <command>"
    echo "Allowed databases: hr_dev, hr_migration_test"
    echo "Allowed commands: info, validate, migrate, baseline"
    exit 1
fi

case "$DATABASE" in
    hr_dev|hr_migration_test)
        ;;
    *)
        fail "Database not allowed: $DATABASE"
        ;;
esac

case "$COMMAND" in
    info|validate|migrate|baseline)
        ;;
    *)
        fail "Command not allowed: $COMMAND"
        ;;
esac

if [[ "$COMMAND" == "baseline" && "$DATABASE" != "hr_dev" ]]; then
    fail "Baseline is only allowed for hr_dev"
fi

# ==========================================
# INFRASTRUCTURE VALIDATION
# ==========================================

docker info >/dev/null 2>&1 \
    || fail "Docker is unavailable"

docker network inspect "$DOCKER_NETWORK" >/dev/null 2>&1 \
    || fail "Docker network not found"

[[ -d "$MIGRATIONS_DIR" ]] \
    || fail "Migration directory not found"

[[ -r "$CONFIG_FILE" ]] \
    || fail "Flyway configuration not found"

# ==========================================
# CREDENTIALS
# ==========================================

export FLYWAY_USER="${FLYWAY_USER:-postgres}"

if [[ -z "${FLYWAY_PASSWORD:-}" ]]; then

    if [[ ! -t 0 ]]; then
        fail "FLYWAY_PASSWORD must be provided"
    fi

    read -r -s -p "PostgreSQL password: " FLYWAY_PASSWORD
    echo
fi

[[ -n "$FLYWAY_PASSWORD" ]] \
    || fail "Password cannot be empty"

export FLYWAY_PASSWORD

export FLYWAY_URL="jdbc:postgresql://${DB_HOST}:${DB_PORT}/${DATABASE}"

FLYWAY_ARGS=()

if [[ "$COMMAND" == "baseline" ]]; then

    FLYWAY_ARGS+=("-baselineVersion=6")
    FLYWAY_ARGS+=("-baselineDescription=Existing HR Database V6")

    log "WARNING: Baselining existing database"
    log "Target database: $DATABASE"
    log "Baseline version: 6"

    read -r -p "Type BASELINE to confirm: " CONFIRMATION

    [[ "$CONFIRMATION" == "BASELINE" ]] \
        || fail "Baseline operation cancelled"

fi

# ==========================================
# EXECUTE FLYWAY
# ==========================================

log "========================================"
log "FLYWAY DATABASE MIGRATION"
log "========================================"
log "Database : $DATABASE"
log "Command  : $COMMAND"
log "User     : $FLYWAY_USER"
log "Image    : $FLYWAY_IMAGE"
log "========================================"

START_TIME=$(date +%s)

if docker run --rm \
    --network "$DOCKER_NETWORK" \
    -v "$MIGRATIONS_DIR:/flyway/sql:ro" \
    -v "$CONFIG_FILE:/flyway/conf/flyway.conf:ro" \
    -e FLYWAY_URL \
    -e FLYWAY_USER \
    -e FLYWAY_PASSWORD \
    "$FLYWAY_IMAGE" \
    -configFiles=/flyway/conf/flyway.conf \
    "${FLYWAY_ARGS[@]}" \
    "$COMMAND"
then
    END_TIME=$(date +%s)

    log "========================================"
    log "FLYWAY COMMAND COMPLETED SUCCESSFULLY"
    log "Duration: $((END_TIME - START_TIME))s"
    log "========================================"

    exit 0
else
    EXIT_CODE=$?

    log "========================================"
    log "FLYWAY COMMAND FAILED"
    log "Exit code: $EXIT_CODE"
    log "========================================"

    exit "$EXIT_CODE"
fi
