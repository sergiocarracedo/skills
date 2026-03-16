#!/usr/bin/env bash
# ha_rest.sh — Home Assistant REST API client (curl-based)
#
# Required env vars:
#   HA_BASE_URL   e.g. http://homeassistant.local:8123
#   HA_TOKEN      Long-Lived Access Token
#
# Optional env vars:
#   HA_DRY_RUN=1  Print the curl command without executing it
#
# Usage:
#   ha_rest.sh <command> [args...]
#
# Commands (read):
#   health
#   config
#   components
#   services
#   events
#   states
#   state <entity_id>
#   history <entity_id> [start_timestamp] [end_timestamp]
#   logbook [entity_id] [start_timestamp] [end_timestamp]
#   calendars
#   calendar-events <calendar_entity_id> <start_iso> <end_iso>
#   error-log
#
# Commands (write — no confirmation):
#   call <domain> <service> [json_data]
#   call-with-response <domain> <service> [json_data]
#   set-state <entity_id> <json_data>
#   fire-event <event_type> [json_data]
#   render-template <template_string>
#
# Commands (write — REQUIRE --confirm flag):
#   check-config --confirm
#   delete-state <entity_id> --confirm
#
# Dry-run:
#   HA_DRY_RUN=1 ha_rest.sh state light.living_room

set -euo pipefail

# ── helpers ────────────────────────────────────────────────────────────────────

die() { echo "ERROR: $*" >&2; exit 1; }

require_env() {
  if [[ -z "${HA_BASE_URL:-}" ]]; then die "HA_BASE_URL is not set"; fi
  if [[ -z "${HA_TOKEN:-}"    ]]; then die "HA_TOKEN is not set";    fi
}

pretty_json() {
  if command -v jq &>/dev/null; then
    jq .
  else
    cat
  fi
}

# URL-encode a string (pure bash, no python3 required)
urlencode() {
  local string="$1"
  local encoded=""
  local i c
  for (( i=0; i<${#string}; i++ )); do
    c="${string:$i:1}"
    case "$c" in
      [a-zA-Z0-9._~:/@-]) encoded+="$c" ;;
      *) printf -v encoded '%s%%%02X' "$encoded" "'$c" ;;
    esac
  done
  printf '%s' "$encoded"
}

# Execute or dry-run a curl command
run_curl() {
  if [[ "${HA_DRY_RUN:-0}" == "1" ]]; then
    local arg printed="[DRY-RUN] curl"
    for arg in "$@"; do
      printed+=" $(printf '%q' "$arg")"
    done
    echo "$printed"
    return 0
  fi

  local http_code body tmp
  tmp=$(mktemp)

  http_code=$(curl -s -o "$tmp" -w "%{http_code}" "$@")
  body=$(cat "$tmp")
  rm -f "$tmp"

  if [[ "$http_code" -ge 200 && "$http_code" -lt 300 ]]; then
    if [[ -n "$body" ]]; then
      echo "$body" | pretty_json
    else
      echo "OK (HTTP $http_code)"
    fi
  else
    echo "HTTP $http_code" >&2
    if [[ -n "$body" ]]; then echo "$body" >&2; fi
    exit 1
  fi
}

# GET helper
ha_get() {
  local path="$1"
  run_curl \
    -H "Authorization: Bearer ${HA_TOKEN}" \
    -H "Content-Type: application/json" \
    "${HA_BASE_URL}${path}"
}

# POST helper
ha_post() {
  local path="$1"
  local data="${2:-{\}}"
  run_curl \
    -X POST \
    -H "Authorization: Bearer ${HA_TOKEN}" \
    -H "Content-Type: application/json" \
    -d "$data" \
    "${HA_BASE_URL}${path}"
}

# DELETE helper
ha_delete() {
  local path="$1"
  run_curl \
    -X DELETE \
    -H "Authorization: Bearer ${HA_TOKEN}" \
    -H "Content-Type: application/json" \
    "${HA_BASE_URL}${path}"
}

# ── commands ───────────────────────────────────────────────────────────────────

cmd_health()     { ha_get "/api/";        }
cmd_config()     { ha_get "/api/config";  }
cmd_components() { ha_get "/api/components"; }
cmd_services()   { ha_get "/api/services";   }
cmd_events()     { ha_get "/api/events";     }
cmd_states()     { ha_get "/api/states";     }

cmd_state() {
  local entity_id="${1:-}"
  if [[ -z "$entity_id" ]]; then die "Usage: state <entity_id>"; fi
  ha_get "/api/states/${entity_id}"
}

cmd_history() {
  local entity_id="${1:-}"
  local start="${2:-}"
  local end="${3:-}"
  if [[ -z "$entity_id" ]]; then die "Usage: history <entity_id> [start_timestamp] [end_timestamp]"; fi

  local path="/api/history/period"
  if [[ -n "$start" ]]; then path="${path}/${start}"; fi
  path="${path}?filter_entity_id=${entity_id}&minimal_response"
  if [[ -n "$end" ]]; then path="${path}&end_time=$(urlencode "$end")"; fi

  ha_get "$path"
}

cmd_logbook() {
  local entity_id="${1:-}"
  local start="${2:-}"
  local end="${3:-}"

  local path="/api/logbook"
  if [[ -n "$start" ]]; then path="${path}/${start}"; fi

  local sep="?"
  if [[ -n "$entity_id" ]]; then path="${path}${sep}entity=${entity_id}"; sep="&"; fi
  if [[ -n "$end" ]]; then path="${path}${sep}end_time=$(urlencode "$end")"; fi

  ha_get "$path"
}

cmd_calendars() { ha_get "/api/calendars"; }

cmd_calendar_events() {
  local calendar_entity_id="${1:-}"
  local start="${2:-}"
  local end="${3:-}"
  if [[ -z "$calendar_entity_id" || -z "$start" || -z "$end" ]]; then
    die "Usage: calendar-events <calendar_entity_id> <start_iso> <end_iso>"
  fi
  ha_get "/api/calendars/${calendar_entity_id}?start=${start}&end=${end}"
}

cmd_error_log() {
  # error-log returns plain text, not JSON
  if [[ "${HA_DRY_RUN:-0}" == "1" ]]; then
    echo "[DRY-RUN] curl -H 'Authorization: Bearer ***' -H 'Content-Type: application/json' ${HA_BASE_URL}/api/error_log"
    return 0
  fi
  curl -s \
    -H "Authorization: Bearer ${HA_TOKEN}" \
    -H "Content-Type: application/json" \
    "${HA_BASE_URL}/api/error_log"
}

cmd_call() {
  local domain="${1:-}"
  local service="${2:-}"
  local data="${3:-{\}}"
  if [[ -z "$domain" || -z "$service" ]]; then die "Usage: call <domain> <service> [json_data]"; fi
  ha_post "/api/services/${domain}/${service}" "$data"
}

cmd_call_with_response() {
  local domain="${1:-}"
  local service="${2:-}"
  local data="${3:-{\}}"
  if [[ -z "$domain" || -z "$service" ]]; then die "Usage: call-with-response <domain> <service> [json_data]"; fi
  ha_post "/api/services/${domain}/${service}?return_response" "$data"
}

cmd_set_state() {
  local entity_id="${1:-}"
  local data="${2:-}"
  if [[ -z "$entity_id" || -z "$data" ]]; then die "Usage: set-state <entity_id> <json_data>"; fi
  ha_post "/api/states/${entity_id}" "$data"
}

cmd_fire_event() {
  local event_type="${1:-}"
  local data="${2:-{\}}"
  if [[ -z "$event_type" ]]; then die "Usage: fire-event <event_type> [json_data]"; fi
  ha_post "/api/events/${event_type}" "$data"
}

cmd_render_template() {
  local template="${1:-}"
  if [[ -z "$template" ]]; then die "Usage: render-template <template_string>"; fi
  local data
  data=$(printf '{"template": %s}' "$(printf '%s' "$template" | jq -Rs .)")
  ha_post "/api/template" "$data"
}

cmd_check_config() {
  local confirm="${1:-}"
  if [[ "$confirm" != "--confirm" ]]; then
    die "check-config validates HA configuration. Pass --confirm to proceed."
  fi
  ha_post "/api/config/core/check_config" "{}"
}

cmd_delete_state() {
  local entity_id="${1:-}"
  local confirm="${2:-}"
  if [[ -z "$entity_id" ]]; then die "Usage: delete-state <entity_id> --confirm"; fi
  if [[ "$confirm" != "--confirm" ]]; then
    die "delete-state permanently removes entity '${entity_id}'. Pass --confirm to proceed."
  fi
  ha_delete "/api/states/${entity_id}"
}

# ── dispatch ───────────────────────────────────────────────────────────────────

usage() {
  cat <<EOF
Usage: ha_rest.sh <command> [args...]

Environment:
  HA_BASE_URL   Base URL of Home Assistant  (e.g. http://homeassistant.local:8123)
  HA_TOKEN      Long-Lived Access Token
  HA_DRY_RUN=1  Print curl command, do not execute

Commands (read):
  health                                     Check API is up
  config                                     Current HA configuration
  components                                 Loaded components
  services                                   Available services
  events                                     Registered event types
  states                                     All entity states
  state <entity_id>                          Single entity state
  history <entity_id> [start] [end]          State history (minimal_response)
  logbook [entity_id] [start] [end]          Logbook entries
  calendars                                  Calendar entities
  calendar-events <entity> <start> <end>     Calendar events in range
  error-log                                  Current session error log

Commands (write — no confirmation required):
  call <domain> <service> [json]             Call a service
  call-with-response <domain> <service> [j]  Call a service, return response data
  set-state <entity_id> <json>               Set entity state representation only
  fire-event <event_type> [json]             Fire an event
  render-template <template>                 Render a Home Assistant template

Commands (write — REQUIRE --confirm):
  check-config --confirm                     Validate configuration.yaml
  delete-state <entity_id> --confirm         Delete an entity state (irreversible)
EOF
  exit 1
}

require_env

if [[ $# -eq 0 ]]; then usage; fi

COMMAND="$1"
shift || true

case "$COMMAND" in
  health)                cmd_health ;;
  config)                cmd_config ;;
  components)            cmd_components ;;
  services)              cmd_services ;;
  events)                cmd_events ;;
  states)                cmd_states ;;
  state)                 cmd_state "$@" ;;
  history)               cmd_history "$@" ;;
  logbook)               cmd_logbook "$@" ;;
  calendars)             cmd_calendars ;;
  calendar-events)       cmd_calendar_events "$@" ;;
  error-log)             cmd_error_log ;;
  call)                  cmd_call "$@" ;;
  call-with-response)    cmd_call_with_response "$@" ;;
  set-state)             cmd_set_state "$@" ;;
  fire-event)            cmd_fire_event "$@" ;;
  render-template)       cmd_render_template "$@" ;;
  check-config)          cmd_check_config "$@" ;;
  delete-state)          cmd_delete_state "$@" ;;
  *)                     die "Unknown command: ${COMMAND}. Run ha_rest.sh with no args for help." ;;
esac
