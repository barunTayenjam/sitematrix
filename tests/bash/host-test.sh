#!/bin/bash
# Offline tests for configurable site access host (MATRIX_HOST + `./matrix host`).
# Contract:
#   - validate_matrix_host accepts localhost, lan, 127.0.0.1, any 127.*, and strict IPv4
#     (rejects 0.0.0.0, out-of-range octets, leading zeros, hostnames, ports, URLs).
#   - is_local_host identifies loopback & RFC1918 private IPs; rejects public domains/IPs.
#   - resolve_host maps ''|localhost -> localhost, lan -> get_lan_ip, IPv4 -> IPv4.
#   - env_set_var creates/updates KEY=VALUE in .env without disturbing sibling entries
#     and preserves 0600 permissions.
#   - cmd_host shows config (--json valid), sets MATRIX_HOST in .env, rejects invalid values.
#   - cmd_host sync rewrites WP DBs (plain + JSON-escaped), preserves http/https + port,
#     supports --options-only, --dry-run, --running, --all, --sites=, skips non-local
#     domains unless --force, skips non-wp sites, and is idempotent.
#   - CLI env override (`MATRIX_HOST=...`) beats .env on matrix startup.

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT

mkdir -p "$SANDBOX/bin" "$SANDBOX/logs" "$SANDBOX/state"
cp "$REPO_ROOT/tests/bash/bin/docker" "$SANDBOX/bin/docker"
cp "$REPO_ROOT/tests/bash/bin/matrix-compose-stub" "$SANDBOX/bin/matrix-compose-stub"
cp "$REPO_ROOT/tests/bash/bin/matrix-compose-stub" "$SANDBOX/bin/docker-compose"
cp "$REPO_ROOT/tests/bash/bin/matrix-compose-stub" "$SANDBOX/bin/podman-compose"
cp "$REPO_ROOT/tests/bash/bin/stub-common.sh" "$SANDBOX/bin/stub-common.sh"
chmod +x "$SANDBOX/bin/"*
export PATH="$SANDBOX/bin:$PATH"
export STUB_DIR="$SANDBOX/state"
export PROJECT_ROOT="$SANDBOX"
export COMPOSE_FILE="$SANDBOX/docker-compose.yml"
export CONTAINER_RUNTIME="docker"
export DOCKER_COMPOSE="matrix-compose-stub"

: > "$STUB_DIR/running.txt"
: > "$STUB_DIR/all.txt"
: > "$STUB_DIR/ports.txt"
: > "$STUB_DIR/portmap.txt"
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
    local desc="$1" needle="$2" file="$3"
    if grep -qF -- "$needle" "$file" 2>/dev/null; then pass; else fail "$desc — '$needle' not found in $file"; fi
}

log_info() { echo "INFO: $1"; }
log_warning() { echo "WARN: $1"; }
log_success() { echo "OK: $1"; }
log_error() { echo "ERR: $1"; }
output_json() { echo "$1"; }
error_json() { echo "{\"success\":false,\"error\":{\"code\":\"$1\",\"message\":\"$2\"}}"; return 1; }
log_activity() { :; }

unset MATRIX_HOST MATRIX_HOST_FROM_ENV

# shellcheck disable=SC1090,SC1091
source "$REPO_ROOT/config/validation.sh"
# shellcheck disable=SC1090,SC1091
source "$REPO_ROOT/scripts/helpers.sh"
# shellcheck disable=SC1090,SC1091
source "$REPO_ROOT/scripts/host-lib.sh"

# Override get_lan_ip deterministically for tests
get_lan_ip() { echo "192.168.31.99"; }

# ---- T1: validate_matrix_host ------------------------------------------------
for good in localhost lan 127.0.0.1 127.0.1.1 127.255.255.254 192.168.31.207 10.0.0.1 172.20.10.3; do
    validate_matrix_host "$good"
    assert_eq "T1 accept '$good'" "0" "$?"
done

for bad in "" 0.0.0.0 256.0.0.1 192.168.01.1 127.0.0.1:8202 http://localhost example.com "192.168.1.1;id" 1.2.3; do
    validate_matrix_host "$bad"
    assert_eq "T1 reject '$bad'" "1" "$?"
done

# ---- T2: is_local_host -------------------------------------------------------
for loc in localhost 127.0.0.1 127.0.5.9 10.1.2.3 172.16.0.1 172.20.10.3 172.31.255.1 192.168.31.207 169.254.1.2; do
    is_local_host "$loc"
    assert_eq "T2 local '$loc'" "0" "$?"
done

for nonloc in alteryxconnectors.grazitti.com www.searchunify.com 8.8.8.8 172.15.0.1 172.32.0.1 192.169.1.1; do
    is_local_host "$nonloc"
    assert_eq "T2 non-local '$nonloc'" "1" "$?"
done

# ---- T3: resolve_host --------------------------------------------------------
assert_eq "T3 empty -> localhost" "localhost" "$(resolve_host "")"
assert_eq "T3 localhost -> localhost" "localhost" "$(resolve_host "localhost")"
assert_eq "T3 127.0.0.1 -> 127.0.0.1" "127.0.0.1" "$(resolve_host "127.0.0.1")"
assert_eq "T3 127.0.1.1 -> 127.0.1.1" "127.0.1.1" "$(resolve_host "127.0.1.1")"
assert_eq "T3 lan -> stubbed LAN IP" "192.168.31.99" "$(resolve_host "lan")"
assert_eq "T3 explicit IP -> explicit IP" "10.20.30.40" "$(resolve_host "10.20.30.40")"

# ---- T4: env_set_var ---------------------------------------------------------
cat > "$SANDBOX/.env" << 'EOF'
MYSQL_USER=wp_user
MYSQL_PASSWORD=super_secret_value
DOMAIN_SUFFIX=127.0.0.1.nip.io
EOF
chmod 600 "$SANDBOX/.env"

env_set_var "$SANDBOX/.env" "MATRIX_HOST" "127.0.0.1"
assert_contains "T4 append MATRIX_HOST" "MATRIX_HOST=127.0.0.1" "$SANDBOX/.env"
assert_contains "T4 preserves secrets" "MYSQL_PASSWORD=super_secret_value" "$SANDBOX/.env"

env_set_var "$SANDBOX/.env" "MATRIX_HOST" "lan"
assert_eq "T4 single MATRIX_HOST line" "1" "$(grep -c '^MATRIX_HOST=' "$SANDBOX/.env")"
assert_contains "T4 updated in-place" "MATRIX_HOST=lan" "$SANDBOX/.env"
assert_contains "T4 still preserves secrets" "MYSQL_PASSWORD=super_secret_value" "$SANDBOX/.env"

perms=$(stat -f '%Lp' "$SANDBOX/.env" 2>/dev/null || stat -c '%a' "$SANDBOX/.env" 2>/dev/null)
assert_eq "T4 .env remains 600" "600" "$perms"

# ---- T5: cmd_host show & set + JSON contract ---------------------------------
MATRIX_HOST="localhost"
HOST_IP="localhost"
out_json=$(cmd_host --json)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"] is True and d["configured"]=="localhost" and d["resolved"]=="localhost" and d["lanIp"]=="192.168.31.99"' "$out_json"
assert_eq "T5 host --json valid" "0" "$?"

out_set=$(cmd_host 127.0.0.1 --json)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"] is True and d["configured"]=="127.0.0.1" and d["resolved"]=="127.0.0.1"' "$out_set"
assert_eq "T5 host 127.0.0.1 --json valid" "0" "$?"
assert_contains "T5 .env written 127.0.0.1" "MATRIX_HOST=127.0.0.1" "$SANDBOX/.env"

out_lan=$(cmd_host lan --json)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"] is True and d["configured"]=="lan" and d["resolved"]=="192.168.31.99"' "$out_lan"
assert_eq "T5 host lan --json resolves IP" "0" "$?"
assert_contains "T5 .env written lan" "MATRIX_HOST=lan" "$SANDBOX/.env"

# Invalid host rejected
out_bad=$(cmd_host bogus.host --json 2>&1)
rc_bad=$?
assert_eq "T5 invalid host rc=1" "1" "$rc_bad"
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"] is False and d["error"]["code"]=="INVALID_HOST"' "$out_bad"
assert_eq "T5 invalid host error_json" "0" "$?"

# Dry-run does not mutate .env
cmd_host localhost --dry-run >/dev/null 2>&1
assert_contains "T5 dry-run leaves .env unchanged" "MATRIX_HOST=lan" "$SANDBOX/.env"

# ---- T6: cmd_host sync (plain, JSON-escaped, HTTPS, non-local guard, modes) --
mkdir -p "$SANDBOX/wp_su26" "$SANDBOX/wp_al2026" "$SANDBOX/wp_prod" "$SANDBOX/wp_docs"
echo "grav" > "$SANDBOX/wp_docs/.matrix-type"
printf 'wp_db\nwp_su26\nwp_al2026\n' > "$STUB_DIR/running.txt"

# Mock WP-CLI returning per-site siteurl and recording mutating calls
run_wp_cli() {
    local site="$1"; shift
    if [[ "$1" == "option" && "$2" == "get" && "$3" == "siteurl" ]]; then
        case "$site" in
            su26)   echo "http://192.168.31.207:8202/" ;;
            al2026) echo "https://192.168.31.207:9213" ;;
            prod)   echo "https://alteryxconnectors.grazitti.com" ;;
        esac
        return 0
    fi
    echo "$site $*" >> "$STUB_DIR/wp-cli-calls.txt"
    return 0
}

# T6.1: full sync to localhost on su26 (HTTP) and al2026 (HTTPS)
: > "$STUB_DIR/wp-cli-calls.txt"
MATRIX_HOST="localhost"
HOST_IP="localhost"
cmd_host sync su26 al2026 >/dev/null 2>&1
assert_eq "T6.1 sync rc=0" "0" "$?"
assert_contains "T6.1 su26 plain replace" "su26 search-replace http://192.168.31.207:8202 http://localhost:8202 --all-tables" "$STUB_DIR/wp-cli-calls.txt"
assert_contains "T6.1 su26 escaped replace" 'su26 search-replace http:\/\/192.168.31.207:8202 http:\/\/localhost:8202 --all-tables' "$STUB_DIR/wp-cli-calls.txt"
assert_contains "T6.1 al2026 preserves https + 9213" "al2026 search-replace https://192.168.31.207:9213 https://localhost:9213 --all-tables" "$STUB_DIR/wp-cli-calls.txt"
assert_contains "T6.1 cache flush called" "su26 cache flush" "$STUB_DIR/wp-cli-calls.txt"

# T6.2: --options-only updates only siteurl & home
: > "$STUB_DIR/wp-cli-calls.txt"
cmd_host sync su26 --options-only >/dev/null 2>&1
assert_contains "T6.2 option update siteurl" "su26 option update siteurl http://localhost:8202" "$STUB_DIR/wp-cli-calls.txt"
assert_contains "T6.2 option update home" "su26 option update home http://localhost:8202" "$STUB_DIR/wp-cli-calls.txt"
assert_eq "T6.2 no search-replace in options-only" "0" "$(grep -c 'search-replace' "$STUB_DIR/wp-cli-calls.txt" || true)"

# T6.3: --dry-run makes zero mutating calls
: > "$STUB_DIR/wp-cli-calls.txt"
cmd_host sync su26 --options-only --dry-run >/dev/null 2>&1
assert_eq "T6.3 dry-run zero wp mutations" "0" "$(wc -l < "$STUB_DIR/wp-cli-calls.txt" | tr -d ' ')"

# T6.4: non-local production domain skipped by default, overridden by --force
: > "$STUB_DIR/wp-cli-calls.txt"
sync_prod_json=$(cmd_host sync prod --json)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"] is True and d["results"][0]["status"]=="skipped"' "$sync_prod_json"
assert_eq "T6.4 prod domain skipped by default" "0" "$?"
assert_eq "T6.4 prod zero wp mutations" "0" "$(wc -l < "$STUB_DIR/wp-cli-calls.txt" | tr -d ' ')"

# T6.5: non-wp site (grav) skipped gracefully
sync_grav_json=$(cmd_host sync docs --json)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"] is True and d["results"][0]["status"]=="skipped"' "$sync_grav_json"
assert_eq "T6.5 non-wp skipped cleanly" "0" "$?"

# T6.6: idempotent when already on target host
: > "$STUB_DIR/wp-cli-calls.txt"
MATRIX_HOST="192.168.31.207"
HOST_IP="192.168.31.207"
sync_same_json=$(cmd_host sync su26 --json)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"] is True and d["results"][0]["status"]=="unchanged"' "$sync_same_json"
assert_eq "T6.6 unchanged when already matching" "0" "$?"
assert_eq "T6.6 zero wp mutations when unchanged" "0" "$(wc -l < "$STUB_DIR/wp-cli-calls.txt" | tr -d ' ')"

# T6.7: sync requires target selection
cmd_host sync >/dev/null 2>&1
assert_eq "T6.7 sync without targets fails" "1" "$?"

# T6.8: flip + sync combined in one command (`matrix host 127.0.0.1 --sites=su26 --json`)
: > "$STUB_DIR/wp-cli-calls.txt"
combo_json=$(cmd_host 127.0.0.1 --sites=su26 --json)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"] is True and d["configured"]=="127.0.0.1" and d["sync"]["results"][0]["status"]=="updated"' "$combo_json"
assert_eq "T6.8 combined set+sync JSON" "0" "$?"
assert_contains "T6.8 replaced to 127.0.0.1" "su26 search-replace http://192.168.31.207:8202 http://127.0.0.1:8202" "$STUB_DIR/wp-cli-calls.txt"

# ---- T7: env override beats .env in real ./matrix invocation -----------------
env_set_var "$SANDBOX/.env" "MATRIX_HOST" "localhost"
# Run a real subshell with matrix-style env loading
override_out=$(MATRIX_HOST=127.0.0.1 bash -c '
    PROJECT_ROOT="'"$SANDBOX"'"
    _matrix_host_override="${MATRIX_HOST:-}"
    MATRIX_HOST_FROM_ENV=0
    [[ -n "$_matrix_host_override" ]] && MATRIX_HOST_FROM_ENV=1
    set -a; source "$PROJECT_ROOT/.env"; set +a
    [[ -n "$_matrix_host_override" ]] && MATRIX_HOST="$_matrix_host_override"
    source "'"$REPO_ROOT"'/scripts/helpers.sh"
    echo "$HOST_IP"
')
assert_eq "T7 env override beats .env" "127.0.0.1" "$override_out"

echo ""
echo "host tests: $PASS passed, $FAIL failed"
[[ "$FAIL" -eq 0 ]]
