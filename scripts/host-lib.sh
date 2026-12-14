#!/bin/bash
# host-lib.sh — Configurable site/service access host for SiteMatrix.
#
# Persists MATRIX_HOST in .env (`localhost`, `127.0.0.1`, any `127.*` or IPv4,
# or `lan` for dynamic LAN IP detection) and optionally syncs selected WordPress
# site databases so siteurl/home and embedded URLs match the configured host.
#
# Sourced by `matrix` after helpers.sh. Pure bash 3.2 compatible.

set -uo pipefail

# Update or append KEY=VALUE in a dotenv file without touching other lines.
# Preserves restrictive 0600 permissions when creating or rewriting .env.
env_set_var() {
    local env_file="${1:-}"
    local key="${2:-}"
    local value="${3:-}"

    if [[ -z "$env_file" || -z "$key" ]]; then
        log_error "env_set_var requires <file> <key> <value>"
        return 1
    fi

    mkdir -p "$(dirname "$env_file")"

    local tmp
    tmp=$(mktemp)

    if [[ -f "$env_file" ]]; then
        awk -v k="$key" -v v="$value" '
            BEGIN { replaced = 0 }
            $0 ~ ("^[[:space:]]*" k "=") {
                if (!replaced) {
                    print k "=" v
                    replaced = 1
                }
                next
            }
            { print }
            END {
                if (!replaced) {
                    print k "=" v
                }
            }
        ' "$env_file" > "$tmp"
    else
        printf '%s=%s\n' "$key" "$value" > "$tmp"
    fi

    mv "$tmp" "$env_file"
    chmod 600 "$env_file" 2>/dev/null || true
}

# Report where the current MATRIX_HOST value came from: env | .env | default.
host_config_source() {
    local env_file="$PROJECT_ROOT/.env"
    if [[ "${MATRIX_HOST_FROM_ENV:-0}" == "1" ]]; then
        echo "env"
    elif [[ -f "$env_file" ]] && grep -qE '^[[:space:]]*MATRIX_HOST=' "$env_file" 2>/dev/null; then
        echo ".env"
    else
        echo "default"
    fi
}

# Escape a string for safe inclusion inside JSON double quotes.
_host_json_escape() {
    local s="${1:-}"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    printf '%s' "$s"
}

# JSON-safe logging wrappers (suppressed when --json is active).
_host_log_info()    { [[ "${HOST_JSON_MODE:-false}" == "true" ]] || log_info "$1"; }
_host_log_success() { [[ "${HOST_JSON_MODE:-false}" == "true" ]] || log_success "$1"; }
_host_log_warning() { [[ "${HOST_JSON_MODE:-false}" == "true" ]] || log_warning "$1"; }
_host_log_error()   { [[ "${HOST_JSON_MODE:-false}" == "true" ]] || log_error "$1"; }

# Show current host configuration (human or --json).
host_show() {
    local json="${1:-${JSON_OUTPUT:-false}}"
    local configured="${MATRIX_HOST:-localhost}"
    local resolved
    resolved=$(resolve_host "$configured")
    local lan_ip
    lan_ip=$(get_lan_ip)
    local source
    source=$(host_config_source)
    local env_file="$PROJECT_ROOT/.env"

    if [[ "$json" == "true" ]]; then
        output_json "{\"success\":true,\"configured\":\"$(_host_json_escape "$configured")\",\"resolved\":\"$(_host_json_escape "$resolved")\",\"lanIp\":\"$(_host_json_escape "$lan_ip")\",\"source\":\"$(_host_json_escape "$source")\",\"envFile\":\"$(_host_json_escape "$env_file")\"}"
        return 0
    fi

    log_info "Site Access Host Configuration"
    echo ""
    printf "  %-16s %s (%s)\n" "Configured:" "$configured" "$source"
    printf "  %-16s %s\n" "Effective host:" "$resolved"
    printf "  %-16s %s\n" "Detected LAN IP:" "$lan_ip"
    printf "  %-16s %s\n" "Config file:" "$env_file"
    echo ""
    echo "Examples:"
    echo "  ./matrix host localhost                   # Use localhost (default)"
    echo "  ./matrix host 127.0.0.1                   # Use loopback IP"
    echo "  ./matrix host lan                         # Auto-detect current LAN IP"
    echo "  ./matrix host 192.168.31.207              # Pin an explicit IP"
    echo "  ./matrix host lan --sites=su26,gz         # Flip host + sync specific DBs"
    echo "  ./matrix host sync su26 gz                # Sync DBs to current host"
    echo "  ./matrix host sync --running              # Sync running local-URL sites"
}

# Usage helper for `./matrix host --help`.
host_usage() {
    cat << 'EOF'
Usage: ./matrix host [subcommand|target] [options]

Inspect or switch the host used for all SiteMatrix site and service URLs.
Persists MATRIX_HOST in .env (one-off override: MATRIX_HOST=lan ./matrix list).

Targets:
  localhost              Use localhost (default; stable across network changes)
  127.0.0.1 | 127.*      Use a loopback IPv4 address
  lan                    Auto-detect current LAN IP dynamically at runtime
  <IPv4>                 Pin an explicit IPv4 address (e.g. 192.168.31.207)

Subcommands:
  (none) | status | get  Show current host configuration (--json supported)
  set <target> [opts]    Set MATRIX_HOST in .env (same as `./matrix host <target>`)
  sync [sites...] [opts] Update WordPress DB URLs to match the configured host

Sync options (usable with `sync` or directly on `set`/`<target>`):
  --sites=a,b            Sync a comma-separated list of sites
  --site=<name>          Sync a single site (repeatable)
  --running              Sync all currently running WP sites with local URLs
  --all                  Sync all WP sites with local URLs
  --options-only         Update only siteurl and home options (faster)
  --dry-run              Preview changes without writing .env or databases
  --force                Allow syncing sites whose current siteurl is a non-local domain
  --json                 Machine-readable JSON output
EOF
}

# Sync one WordPress site's database URLs to <target_host>, preserving its
# existing scheme (http vs https) and port.
# Sets global HOST_SYNC_LAST_STATUS to: updated | unchanged | skipped | dry_run | error
# and HOST_SYNC_LAST_DETAIL with a short human description.
host_sync_site() {
    local site="${1:-}"
    local target_host="${2:-}"
    local options_only="${3:-false}"
    local dry_run="${4:-false}"
    local force="${5:-false}"

    HOST_SYNC_LAST_STATUS="error"
    HOST_SYNC_LAST_DETAIL=""

    validate_site_name "$site" || {
        HOST_SYNC_LAST_DETAIL="invalid site name"
        return 1
    }

    if ! site_exists "$site"; then
        HOST_SYNC_LAST_DETAIL="site not found"
        _host_log_error "Site '$site' not found"
        return 1
    fi

    local site_type
    site_type=$(get_site_type "$site")
    if [[ "$site_type" != "wp" ]]; then
        HOST_SYNC_LAST_STATUS="skipped"
        HOST_SYNC_LAST_DETAIL="non-wp site ($site_type)"
        _host_log_info "Skipping '$site': non-wp site ($site_type)"
        return 0
    fi

    local current_url=""
    current_url=$(run_wp_cli "$site" option get siteurl --skip-plugins --skip-themes 2>/dev/null | tail -n 1 | tr -d '\r' | sed 's/[[:space:]]*$//') || current_url=""
    if [[ -z "$current_url" ]]; then
        HOST_SYNC_LAST_STATUS="skipped"
        HOST_SYNC_LAST_DETAIL="no siteurl in database"
        _host_log_warning "Skipping '$site': could not read siteurl (database empty or WP not installed)"
        return 0
    fi

    # Strip trailing slash for clean origin parsing
    local clean_url="${current_url%/}"
    local scheme="" authority="" old_host="" old_port=""
    if [[ "$clean_url" =~ ^(https?)://([^/]+)(/.*)?$ ]]; then
        scheme="${BASH_REMATCH[1]}"
        authority="${BASH_REMATCH[2]}"
    else
        HOST_SYNC_LAST_STATUS="skipped"
        HOST_SYNC_LAST_DETAIL="unrecognized siteurl ($current_url)"
        _host_log_warning "Skipping '$site': unrecognized siteurl '$current_url'"
        return 0
    fi

    if [[ "$authority" == *:* ]]; then
        old_host="${authority%%:*}"
        old_port="${authority##*:}"
    else
        old_host="$authority"
        old_port=$(get_site_port "$site")
    fi

    if [[ "$old_host" == "$target_host" ]]; then
        HOST_SYNC_LAST_STATUS="unchanged"
        HOST_SYNC_LAST_DETAIL="already on $clean_url"
        _host_log_info "'$site' is already set to $clean_url"
        return 0
    fi

    if [[ "$force" != "true" ]] && ! is_local_host "$old_host"; then
        HOST_SYNC_LAST_STATUS="skipped"
        HOST_SYNC_LAST_DETAIL="non-local host '$old_host' (use --force to override)"
        _host_log_warning "Skipping '$site': siteurl uses non-local host '$old_host' ($current_url). Pass --force to override."
        return 0
    fi

    local old_origin="${scheme}://${authority}"
    local new_origin="${scheme}://${target_host}"
    if [[ -n "$old_port" ]]; then
        new_origin="${new_origin}:${old_port}"
    fi

    if [[ "$dry_run" == "true" ]]; then
        HOST_SYNC_LAST_STATUS="dry_run"
        HOST_SYNC_LAST_DETAIL="$old_origin -> $new_origin"
        if [[ "$options_only" == "true" ]]; then
            _host_log_info "[dry-run] '$site' (options-only): $old_origin -> $new_origin"
        else
            _host_log_info "[dry-run] '$site': $old_origin -> $new_origin"
            run_wp_cli "$site" search-replace "$old_origin" "$new_origin" --all-tables --dry-run --skip-plugins --skip-themes --quiet 2>/dev/null || true
        fi
        return 0
    fi

    if [[ "$options_only" == "true" ]]; then
        _host_log_info "Updating siteurl & home for '$site': $old_origin -> $new_origin"
        run_wp_cli "$site" option update siteurl "$new_origin" --skip-plugins --skip-themes >/dev/null || {
            HOST_SYNC_LAST_DETAIL="failed to update siteurl"
            _host_log_error "Failed to update siteurl for '$site'"
            return 1
        }
        run_wp_cli "$site" option update home "$new_origin" --skip-plugins --skip-themes >/dev/null || {
            HOST_SYNC_LAST_DETAIL="failed to update home"
            _host_log_error "Failed to update home for '$site'"
            return 1
        }
    else
        _host_log_info "Syncing '$site' database: $old_origin -> $new_origin"
        run_wp_cli "$site" search-replace "$old_origin" "$new_origin" --all-tables --skip-plugins --skip-themes --quiet >/dev/null || {
            HOST_SYNC_LAST_DETAIL="search-replace failed"
            _host_log_error "Failed to search-replace URLs for '$site'"
            return 1
        }
        # Also update JSON-escaped URLs (Elementor, ACF, WooCommerce blocks, etc.)
        local old_escaped="${old_origin//\//\\/}"
        local new_escaped="${new_origin//\//\\/}"
        run_wp_cli "$site" search-replace "$old_escaped" "$new_escaped" --all-tables --skip-plugins --skip-themes --quiet >/dev/null || true
    fi

    run_wp_cli "$site" cache flush --skip-plugins --skip-themes >/dev/null 2>&1 || true

    HOST_SYNC_LAST_STATUS="updated"
    HOST_SYNC_LAST_DETAIL="$old_origin -> $new_origin"
    _host_log_success "Updated '$site': $new_origin"

    if [[ "$scheme" == "https" && "$target_host" != "localhost" && "$target_host" != "127.0.0.1" ]]; then
        if declare -F site_cert_exists >/dev/null 2>&1 && site_cert_exists "$site"; then
            _host_log_warning "Note: '$site' uses HTTPS. If '$target_host' is not in its TLS cert, regenerate with: ./matrix ssl $site --force"
        fi
    fi

    return 0
}

# Sync a list of sites (or --running / --all) to <target_host>.
_host_sync_many() {
    local target_host="$1"
    local select_mode="$2"   # explicit | running | all
    local options_only="$3"
    local dry_run="$4"
    local force="$5"
    local json="$6"
    shift 6
    local sites=("$@")

    # Resolve --running / --all into site list
    if [[ "$select_mode" == "running" || "$select_mode" == "all" ]]; then
        local s
        while IFS= read -r s || [[ -n "$s" ]]; do
            [[ -z "$s" ]] && continue
            if [[ "$select_mode" == "running" ]]; then
                compose_or_container_running "wp_$s" || continue
            fi
            sites+=("$s")
        done <<< "$(get_sites)"
    fi

    if [[ ${#sites[@]} -eq 0 ]]; then
        if [[ "$json" == "true" ]]; then
            output_json "{\"success\":true,\"host\":\"$(_host_json_escape "$target_host")\",\"dryRun\":${dry_run},\"results\":[]}"
        else
            log_warning "No matching sites to sync."
        fi
        return 0
    fi

    # Verify DB container is reachable before touching sites (unless run_wp_cli is stubbed in tests)
    if [[ -z "${MATRIX_HOST_SKIP_DB_CHECK:-}" ]] && ! compose_or_container_running "wp_db"; then
        if [[ "$json" == "true" ]]; then
            error_json "DB_NOT_RUNNING" "Database container 'wp_db' is not running. Start it with: ./matrix start"
        else
            log_error "Database container 'wp_db' is not running. Start it with: ./matrix start"
        fi
        return 1
    fi

    local results_json=""
    local first=true
    local rc=0
    local s
    for s in "${sites[@]}"; do
        [[ -z "$s" ]] && continue
        if ! host_sync_site "$s" "$target_host" "$options_only" "$dry_run" "$force"; then
            rc=1
        fi
        local entry="{\"site\":\"$(_host_json_escape "$s")\",\"status\":\"$(_host_json_escape "$HOST_SYNC_LAST_STATUS")\",\"detail\":\"$(_host_json_escape "$HOST_SYNC_LAST_DETAIL")\"}"
        if [[ "$first" == "true" ]]; then
            results_json="$entry"
            first=false
        else
            results_json="${results_json},${entry}"
        fi
    done

    if [[ "$json" == "true" ]]; then
        output_json "{\"success\":$([[ $rc -eq 0 ]] && echo true || echo false),\"host\":\"$(_host_json_escape "$target_host")\",\"dryRun\":${dry_run},\"results\":[${results_json}]}"
    fi
    return $rc
}

# Main CLI entrypoint: `./matrix host ...`
cmd_host() {
    local json="${JSON_OUTPUT:-false}"
    local action=""
    local target=""
    local select_mode=""
    local options_only="false"
    local dry_run="false"
    local force="false"
    local explicit_sites=()

    # First pass: parse subcommand / target + flags
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --json)
                json="true"
                shift
                ;;
            -h|--help|help)
                host_usage
                return 0
                ;;
            status|get)
                if [[ -z "$action" ]]; then
                    action="status"
                fi
                shift
                ;;
            set)
                if [[ -z "$action" ]]; then
                    action="set"
                fi
                shift
                ;;
            sync)
                if [[ -z "$action" ]]; then
                    action="sync"
                fi
                shift
                ;;
            --running)
                select_mode="running"
                shift
                ;;
            --all)
                select_mode="all"
                shift
                ;;
            --options-only)
                options_only="true"
                shift
                ;;
            --dry-run)
                dry_run="true"
                shift
                ;;
            --force)
                force="true"
                shift
                ;;
            --sites=*)
                local csv="${1#--sites=}"
                local old_ifs="$IFS"
                IFS=','
                local item
                for item in $csv; do
                    [[ -n "$item" ]] && explicit_sites+=("$item")
                done
                IFS="$old_ifs"
                [[ -z "$select_mode" ]] && select_mode="explicit"
                shift
                ;;
            --site=*)
                local one="${1#--site=}"
                [[ -n "$one" ]] && explicit_sites+=("$one")
                [[ -z "$select_mode" ]] && select_mode="explicit"
                shift
                ;;
            --*)
                if [[ "$json" == "true" ]]; then
                    error_json "INVALID_OPTION" "Unknown option: $1"
                else
                    log_error "Unknown option: $1"
                    host_usage
                fi
                return 1
                ;;
            *)
                if [[ "$action" == "sync" ]]; then
                    explicit_sites+=("$1")
                    [[ -z "$select_mode" ]] && select_mode="explicit"
                elif [[ "$action" == "set" && -z "$target" ]]; then
                    target="$1"
                elif [[ -z "$action" ]]; then
                    action="set"
                    target="$1"
                else
                    if [[ "$json" == "true" ]]; then
                        error_json "INVALID_ARGS" "Unexpected argument: $1"
                    else
                        log_error "Unexpected argument: $1"
                        host_usage
                    fi
                    return 1
                fi
                shift
                ;;
        esac
    done

    local HOST_JSON_MODE="$json"

    # Default action with no args: show current config
    if [[ -z "$action" || "$action" == "status" ]]; then
        host_show "$json"
        return $?
    fi

    if [[ "$action" == "sync" ]]; then
        if [[ -z "$select_mode" ]]; then
            if [[ "$json" == "true" ]]; then
                error_json "HOST_SYNC_NO_TARGET" "Specify site name(s), --sites=a,b, --running, or --all"
            else
                log_error "Specify site name(s), --sites=a,b, --running, or --all"
                echo "Example: ./matrix host sync su26 gz"
            fi
            return 1
        fi
        local effective
        effective=$(resolve_host "${MATRIX_HOST:-localhost}")
        if [[ ${#explicit_sites[@]} -gt 0 ]]; then
            _host_sync_many "$effective" "$select_mode" "$options_only" "$dry_run" "$force" "$json" "${explicit_sites[@]}"
        else
            _host_sync_many "$effective" "$select_mode" "$options_only" "$dry_run" "$force" "$json"
        fi
        return $?
    fi

    # action == set
    if [[ -z "$target" ]]; then
        if [[ "$json" == "true" ]]; then
            error_json "HOST_MISSING" "Host target required (localhost | 127.0.0.1 | lan | <IPv4>)"
        else
            log_error "Host target required (localhost | 127.0.0.1 | lan | <IPv4>)"
        fi
        return 1
    fi

    # Normalize localhost / lan case-insensitively
    local normalized
    normalized=$(echo "$target" | tr '[:upper:]' '[:lower:]')
    if ! validate_matrix_host "$normalized"; then
        if [[ "$json" == "true" ]]; then
            error_json "INVALID_HOST" "Invalid host '$target'. Use localhost, lan, 127.0.0.1 (or 127.*), or a valid IPv4 address."
        else
            log_error "Invalid host '$target'. Use localhost, lan, 127.0.0.1 (or 127.*), or a valid IPv4 address."
        fi
        return 1
    fi

    local resolved
    resolved=$(resolve_host "$normalized")
    local env_file="$PROJECT_ROOT/.env"

    if [[ "$dry_run" == "true" ]]; then
        _host_log_info "[dry-run] Would set MATRIX_HOST=$normalized (effective: $resolved) in $env_file"
    else
        env_set_var "$env_file" "MATRIX_HOST" "$normalized" || return 1
        MATRIX_HOST="$normalized"
        HOST_IP="$resolved"
        export MATRIX_HOST HOST_IP
        _host_log_success "Host configured: MATRIX_HOST=$normalized (effective: $resolved)"

        # macOS only aliases 127.0.0.1 on lo0 by default; warn if a custom 127.* isn't aliased yet.
        if [[ "$(uname)" == "Darwin" && "$normalized" =~ ^127\. && "$normalized" != "127.0.0.1" ]]; then
            if command -v ifconfig >/dev/null 2>&1 && ! ifconfig lo0 2>/dev/null | grep -qF "inet ${normalized} "; then
                _host_log_warning "macOS lo0 does not have $normalized aliased yet. Bind it with:"
                _host_log_info "  sudo ifconfig lo0 alias $normalized up"
            fi
        fi

        if declare -F log_activity >/dev/null 2>&1; then
            log_activity "HOST" "system" "MATRIX_HOST=$normalized (resolved=$resolved)" 2>/dev/null || true
        fi
    fi

    # If user also requested DB sync, run it now
    if [[ -n "$select_mode" ]]; then
        local sync_rc=0
        if [[ "$json" == "true" ]]; then
            # Capture sync results inside combined JSON response
            local sync_json=""
            if [[ ${#explicit_sites[@]} -gt 0 ]]; then
                sync_json=$(_host_sync_many "$resolved" "$select_mode" "$options_only" "$dry_run" "$force" "true" "${explicit_sites[@]}") || sync_rc=$?
            else
                sync_json=$(_host_sync_many "$resolved" "$select_mode" "$options_only" "$dry_run" "$force" "true") || sync_rc=$?
            fi
            output_json "{\"success\":$([[ $sync_rc -eq 0 ]] && echo true || echo false),\"configured\":\"$(_host_json_escape "$normalized")\",\"resolved\":\"$(_host_json_escape "$resolved")\",\"dryRun\":${dry_run},\"sync\":${sync_json:-null}}"
            return $sync_rc
        else
            if [[ ${#explicit_sites[@]} -gt 0 ]]; then
                _host_sync_many "$resolved" "$select_mode" "$options_only" "$dry_run" "$force" "false" "${explicit_sites[@]}" || sync_rc=$?
            else
                _host_sync_many "$resolved" "$select_mode" "$options_only" "$dry_run" "$force" "false" || sync_rc=$?
            fi
            return $sync_rc
        fi
    fi

    if [[ "$json" == "true" ]]; then
        output_json "{\"success\":true,\"configured\":\"$(_host_json_escape "$normalized")\",\"resolved\":\"$(_host_json_escape "$resolved")\",\"dryRun\":${dry_run}}"
    else
        log_info "To sync WordPress site databases to '$resolved': ./matrix host sync <site...>  (or --running / --all)"
    fi
    return 0
}
