#!/bin/bash
# Offline tests for `matrix import-db` (dump import lifecycle).
# Contract:
#   import_db <site> <dump> [--reset-db]
#   - refuses to import into a non-empty database unless --reset-db is given
#     (dumps usually lack DROP TABLE, so a re-run dies with ERROR 1050 mid-file)
#   - stops a running site before the import and starts it again afterwards,
#     even when the import fails (WordPress writes into the half-built
#     wp_options -> option_id=0 duplicates -> the dump's trailing
#     ALTER TABLE ... ADD PRIMARY KEY fails with ERROR 1062)
#   - keeps MySQL's stderr in logs/db-import-*.log so the next failure is not
#     reported as a bare "Failed to import database"
#   Seams (re-stubbed here): db_tables_count, db_reset, db_import_dump

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT

mkdir -p "$SANDBOX/bin" "$SANDBOX/logs" "$SANDBOX/state"
cp "$REPO_ROOT/tests/bash/bin/docker" "$SANDBOX/bin/docker"
cp "$REPO_ROOT/tests/bash/bin/matrix-compose-stub" "$SANDBOX/bin/matrix-compose-stub"
cp "$REPO_ROOT/tests/bash/bin/matrix-compose-stub" "$SANDBOX/bin/docker-compose"
cp "$REPO_ROOT/tests/bash/bin/stub-common.sh" "$SANDBOX/bin/stub-common.sh"
chmod +x "$SANDBOX/bin/"*
export PATH="$SANDBOX/bin:$PATH"
export STUB_DIR="$SANDBOX/state"
export PROJECT_ROOT="$SANDBOX"
export COMPOSE_FILE="$SANDBOX/docker-compose.yml"
export CONTAINER_RUNTIME="docker"
export DOCKER_COMPOSE="matrix-compose-stub"
export ACTIVITY_LOG="$SANDBOX/logs/activity.log"
: > "$STUB_DIR/running.txt"
: > "$STUB_DIR/all.txt"
: > "$STUB_DIR/compose-ps.txt"

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); }
fail() { FAIL=$((FAIL + 1)); echo "FAIL: $1"; }
assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [[ "$expected" == "$actual" ]]; then pass; else fail "$desc — expected '$expected', got '$actual'"; fi
}
assert_contains() {
    local desc="$1" needle="$2" haystack="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then pass; else fail "$desc — '$needle' not found in: $haystack"; fi
}
assert_not_contains() {
    local desc="$1" needle="$2" haystack="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then fail "$desc — '$needle' unexpectedly present"; else pass; fi
}

# shellcheck disable=SC1090,SC1091
source "$REPO_ROOT/config/validation.sh"
# shellcheck disable=SC1090,SC1091
source "$REPO_ROOT/scripts/helpers.sh"
# shellcheck disable=SC1090,SC1091
source "$REPO_ROOT/scripts/compose-lib.sh"
# shellcheck disable=SC1090,SC1091
source "$REPO_ROOT/matrix"
set +e
set -uo pipefail

# Undo matrix sourcing side effects + re-stub (same pattern as other suites).
export PROJECT_ROOT="$SANDBOX"
export COMPOSE_FILE="$SANDBOX/docker-compose.yml"
export DOCKER_COMPOSE="matrix-compose-stub"
export CONTAINER_RUNTIME="docker"
export ACTIVITY_LOG="$SANDBOX/logs/activity.log"

LOG="$STUB_DIR/matrix-log.txt"
: > "$LOG"
log_info() { echo "INFO $*" >> "$LOG"; }
log_warning() { echo "WARN $*" >> "$LOG"; }
log_success() { echo "OK $*" >> "$LOG"; }
log_error() { echo "ERR $*" >> "$LOG"; }
log_activity() { :; }
run_wp_cli() { return 0; }

# --- fixture -------------------------------------------------------------------
create_fixture_site() {
    local site="$1"
    mkdir -p "$PROJECT_ROOT/wp_$site"
    cat > "$PROJECT_ROOT/docker-compose.yml" << EOF
services:
  wp_${site}:
    image: wordpress:php8.3-fpm
    container_name: wp_${site}
    ports:
      - "8203:80"
    volumes:
      - ./wp_${site}:/var/www/html
EOF
    mkdir -p "$PROJECT_ROOT/config/nginx"
}

reset_stub_state() {
    : > "$STUB_DIR/compose-ops.txt"
    : > "$STUB_DIR/db-sql.txt"
    : > "$LOG"
    rm -f "$STUB_DIR/exec-output.txt"
    : > "$STUB_DIR/running.txt"
    : > "$STUB_DIR/compose-ps.txt"
}

create_fixture_site gz
DUMP="$SANDBOX/dump.sql"
echo 'CREATE TABLE wp_options (option_id bigint);' > "$DUMP"

# Seams: import records a marker so ordering against stop/up is assertable.
# Stub mirrors the seam import_db actually calls: db_import_sql (db, file).
db_tables_count() { cat "$STUB_DIR/db-count.txt" 2>/dev/null || echo 0; }
db_reset() { echo "RESET-MARKER $1" >> "$STUB_DIR/compose-ops.txt"; echo "RESET $1" >> "$STUB_DIR/db-sql.txt"; return 0; }
db_import_sql() {
    echo "IMPORT-MARKER $1" >> "$STUB_DIR/compose-ops.txt"
    echo "IMPORT $2 INTO $1" >> "$STUB_DIR/db-sql.txt"
    return 0
}
export -f db_tables_count db_reset db_import_sql

latest_import_log() { ls -t "$PROJECT_ROOT"/logs/db-import-*.log 2>/dev/null | head -1; }

# --- T1 non-empty DB without --reset-db is refused ------------------------------
reset_stub_state
echo 143 > "$STUB_DIR/db-count.txt"
import_db gz "$DUMP"
assert_eq "T1 refusal rc" "1" "$?"
assert_contains "T1 explains --reset-db" "--reset-db" "$(cat "$LOG")"
assert_eq "T1 no reset ran" "0" "$(grep -c RESET-MARKER "$STUB_DIR/compose-ops.txt")"
assert_eq "T1 no import ran" "0" "$(grep -c IMPORT-MARKER "$STUB_DIR/compose-ops.txt")"

# --- T2 empty DB imports without --reset-db ------------------------------------
reset_stub_state
echo 0 > "$STUB_DIR/db-count.txt"
import_db gz "$DUMP"
assert_eq "T2 rc" "0" "$?"
assert_contains "T2 import ran" "IMPORT-MARKER gz_db" "$(cat "$STUB_DIR/compose-ops.txt")"
assert_eq "T2 no reset ran" "0" "$(grep -c RESET-MARKER "$STUB_DIR/compose-ops.txt")"

# --- T3 --reset-db drops the DB before importing -------------------------------
reset_stub_state
echo 143 > "$STUB_DIR/db-count.txt"
import_db gz "$DUMP" --reset-db
assert_eq "T3 rc" "0" "$?"
seq_out=$(cat "$STUB_DIR/compose-ops.txt")
assert_contains "T3 reset ran" "RESET-MARKER gz_db" "$seq_out"
reset_line=$(grep -n RESET-MARKER "$STUB_DIR/compose-ops.txt" | cut -d: -f1)
import_line=$(grep -n IMPORT-MARKER "$STUB_DIR/compose-ops.txt" | cut -d: -f1)
assert_eq "T3 reset before import" "1" "$([[ "$reset_line" -lt "$import_line" ]] && echo 1 || echo 0)"

# --- T4 running site is stopped before import and started after ----------------
reset_stub_state
echo 0 > "$STUB_DIR/db-count.txt"
echo "wp_gz" > "$STUB_DIR/running.txt"
echo "wp_gz" > "$STUB_DIR/compose-ps.txt"
import_db gz "$DUMP"
assert_eq "T4 rc" "0" "$?"
assert_eq "T4 stop, import, start order" "wp_gz
IMPORT-MARKER gz_db
wp_gz" "$(cat "$STUB_DIR/compose-ops.txt")"

# --- T5 stopped site is not restarted ------------------------------------------
reset_stub_state
echo 0 > "$STUB_DIR/db-count.txt"
import_db gz "$DUMP"
assert_eq "T5 rc" "0" "$?"
assert_eq "T5 no compose ops" "0" "$(grep -c wp_gz "$STUB_DIR/compose-ops.txt")"

# --- T6 failed import restarts the site and keeps MySQL stderr -----------------
reset_stub_state
echo 0 > "$STUB_DIR/db-count.txt"
echo "wp_gz" > "$STUB_DIR/running.txt"
echo "wp_gz" > "$STUB_DIR/compose-ps.txt"
rm -f "$PROJECT_ROOT"/logs/db-import-*.log
db_import_sql() {
    echo "IMPORT-MARKER $1" >> "$STUB_DIR/compose-ops.txt"
    echo "ERROR 1062 (23000) at line 5951304: Duplicate entry '0' for key 'PRIMARY'" >&2
    return 1
}
import_db gz "$DUMP"
assert_eq "T6 failure rc" "1" "$?"
assert_eq "T6 site restarted after failure" "wp_gz
IMPORT-MARKER gz_db
wp_gz" "$(cat "$STUB_DIR/compose-ops.txt")"
assert_contains "T6 error names the log file" "db-import-" "$(cat "$LOG")"
logfile=$(latest_import_log)
assert_eq "T6 import log exists" "1" "$([[ -s "$logfile" ]] && echo 1 || echo 0)"
assert_contains "T6 log keeps mysql stderr" "Duplicate entry '0' for key 'PRIMARY'" "$(cat "$logfile" 2>/dev/null)"

# --- T7 successful import leaves no empty log file -----------------------------
reset_stub_state
echo 0 > "$STUB_DIR/db-count.txt"
rm -f "$PROJECT_ROOT"/logs/db-import-*.log
db_import_sql() { echo "IMPORT-MARKER $1" >> "$STUB_DIR/compose-ops.txt"; return 0; }
import_db gz "$DUMP"
assert_eq "T7 rc" "0" "$?"
assert_eq "T7 no log litter" "0" "$(ls "$PROJECT_ROOT"/logs/db-import-*.log 2>/dev/null | wc -l | tr -d ' ')"

# --- T8 missing dump file / unknown site ---------------------------------------
reset_stub_state
import_db gz "$SANDBOX/nope.sql"
assert_eq "T8 missing dump rc" "1" "$?"
assert_contains "T8 missing dump message" "Dump file not found" "$(cat "$LOG")"
import_db ghost "$DUMP"
assert_eq "T8 unknown site rc" "1" "$?"
assert_contains "T8 unknown site message" "not found" "$(cat "$LOG")"

# --- T9 usage when args are missing -------------------------------------------
reset_stub_state
import_db gz
assert_eq "T9 usage rc" "1" "$?"
assert_contains "T9 usage mentions --reset-db" "--reset-db" "$(cat "$LOG")"

# --- T10 import uses the live seam: markers show correct arg order ----------
# Regression: export-import-lib.sh also defines db_import_dump (gunzip version).
# It shadowed helpers.sh's identically named db_import_dump because matrix sources
# the lib last, so import_db passed (db_name, sql_file) to the gunzip version:
# gunzip choked on "gz_db" and mysql got a host tmp path as database
# (ERROR 1049). Re-source the lib to verify that even with it present, import_db
# uses the correct seam name (db_import_sql) — arg order stays correct.
reset_stub_state
echo 0 > "$STUB_DIR/db-count.txt"
# shellcheck disable=SC1090,SC1091
source "$REPO_ROOT/scripts/export-import-lib.sh"
# T7 leaves a one-line seam stub; restore the full stub so both markers assert.
db_import_sql() {
    echo "IMPORT-MARKER $1" >> "$STUB_DIR/compose-ops.txt"
    echo "IMPORT $2 INTO $1" >> "$STUB_DIR/db-sql.txt"
    return 0
}
import_db gz "$DUMP"
rc=$?
assert_eq "T10 rc" "0" "$rc"
assert_contains "T10 ops has IMPORT-MARKER" "IMPORT-MARKER gz_db" "$(cat "$STUB_DIR/compose-ops.txt")"
assert_contains "T10 db-sql has INTO gz_db" "INTO gz_db" "$(cat "$STUB_DIR/db-sql.txt")"

echo ""
echo "import-db tests: $PASS passed, $FAIL failed"
[[ "$FAIL" -eq 0 ]]
