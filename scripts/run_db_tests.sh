
#!/usr/bin/env bash

set -Eeuo pipefail

# ==========================================
# HR DATABASE REGRESSION TEST RUNNER
# ==========================================

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT_DIR"

DATABASE="${1:-hr_dev}"

# Validate target database
case "$DATABASE" in
    hr_dev|hr_migration_test)
        ;;
    *)
        echo "ERROR: Invalid target database: $DATABASE"
        echo "Allowed databases: hr_dev, hr_migration_test"
        exit 1
        ;;
esac

DB_USER="postgres"
TEST_DIR="$ROOT_DIR/database/tests"

START_TIME=$(date +%s)

TOTAL=0
PASSED=0
FAILED=0

TEST_FILES=(
    "01_test_hr_data.sql"
    "02_test_hr_views.sql"
    "03_test_hr_routines.sql"
    "04_test_hr_audit.sql"
    "05_test_hr_security.sql"
    "06_test_hr_runtime_security.sql"
    "07_test_hr_indexes.sql"
)

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

summary() {
    local end_time
    local duration

    end_time=$(date +%s)
    duration=$((end_time - START_TIME))

    log "========================================"
    log "REGRESSION TEST SUMMARY"
    log "========================================"
    log "Scheduled suites : ${#TEST_FILES[@]}"
    log "Executed suites  : $TOTAL"
    log "Passed suites    : $PASSED"
    log "Failed suites    : $FAILED"
    log "Skipped suites   : $((${#TEST_FILES[@]} - TOTAL))"
    log "Execution time   : ${duration}s"
    log "========================================"
}

log "========================================"
log "HR DATABASE REGRESSION TESTS"
log "========================================"
log "Database: $DATABASE"
log "Test directory: $TEST_DIR"

# Validate database connectivity

if ! docker compose exec -T postgres \
    psql -X -U "$DB_USER" -d "$DATABASE" \
    -v ON_ERROR_STOP=1 \
    -Atqc "SELECT 1" > /dev/null 2>&1
then
    log "ERROR: PostgreSQL is unavailable"
    log "Run ./scripts/recover_db.sh first"
    exit 1
fi

log "Database connectivity validated"

# Validate all required test files

for test_file in "${TEST_FILES[@]}"; do
    if [[ ! -r "$TEST_DIR/$test_file" ]]; then
        log "ERROR: Missing or unreadable test file: $test_file"
        exit 1
    fi
done

log "All required test files validated"

# Execute regression tests

for test_file in "${TEST_FILES[@]}"; do

    TOTAL=$((TOTAL + 1))

    TEST_START=$(date +%s)

    log "----------------------------------------"
    log "Executing: $test_file"
    log "----------------------------------------"

    if docker compose exec -T postgres \
        psql -X \
        -U "$DB_USER" \
        -d "$DATABASE" \
        -v ON_ERROR_STOP=1 \
        -f - < "$TEST_DIR/$test_file"
    then
        PASSED=$((PASSED + 1))

        TEST_END=$(date +%s)

        log "PASS: $test_file"
        log "Duration: $((TEST_END - TEST_START))s"
    else
        FAILED=$((FAILED + 1))

        log "FAIL: $test_file"
        log "Stopping regression test execution"

        summary

        exit 1
    fi

done

summary

log "ALL REGRESSION TESTS PASSED"

exit 0
