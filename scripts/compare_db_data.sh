
#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

SOURCE_DB="hr_dev"
TARGET_DB="hr_migration_test"

PASSED=0
FAILED=0

TABLES=(
    "regions:region_id"
    "countries:country_id"
    "locations:location_id"
    "jobs:job_id"
    "departments:department_id"
    "employees:employee_id"
    "job_history:employee_id,start_date"
    "salary_audit:audit_id"
)

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

get_checksum() {
    local database="$1"
    local table="$2"
    local order_by="$3"

    docker compose exec -T postgres \
        psql -X -q -U postgres -d "$database" \
        -v ON_ERROR_STOP=1 \
        -c "COPY (
                SELECT *
                FROM hr.$table
                ORDER BY $order_by
            ) TO STDOUT WITH (FORMAT CSV)" \
        | sha256sum \
        | awk '{print $1}'
}

log "========================================"
log "DATABASE DATA EQUIVALENCE VALIDATION"
log "========================================"
log "Source: $SOURCE_DB"
log "Target: $TARGET_DB"

for entry in "${TABLES[@]}"; do

    TABLE="${entry%%:*}"
    ORDER_BY="${entry#*:}"

    SOURCE_HASH=$(get_checksum "$SOURCE_DB" "$TABLE" "$ORDER_BY")
    TARGET_HASH=$(get_checksum "$TARGET_DB" "$TABLE" "$ORDER_BY")

    log "----------------------------------------"
    log "Table: $TABLE"
    log "Source checksum: $SOURCE_HASH"
    log "Target checksum: $TARGET_HASH"

    if [[ "$SOURCE_HASH" == "$TARGET_HASH" ]]; then
        log "PASS: Data is identical"
        PASSED=$((PASSED + 1))
    else
        log "FAIL: Data mismatch detected"
        FAILED=$((FAILED + 1))
    fi

done

log "========================================"
log "DATA EQUIVALENCE SUMMARY"
log "========================================"
log "Tables compared : ${#TABLES[@]}"
log "Passed          : $PASSED"
log "Failed          : $FAILED"
log "========================================"

if [[ "$FAILED" -gt 0 ]]; then
    log "DATA EQUIVALENCE VALIDATION FAILED"
    exit 1
fi

log "ALL DATA EQUIVALENCE TESTS PASSED"

exit 0
