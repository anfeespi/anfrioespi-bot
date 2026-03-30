#!/bin/bash
# logger.sh - Structured JSON logger for shell scripts
#
# Emits single-line JSON log entries to stdout.
# Source this file in any shell script: source /usr/local/bin/logger.sh
#
# Usage:
#   log_info  "boot.started" "Agent starting" '{"version":"1.0.0"}'
#   log_warn  "boot.credentials_missing" "Missing GITHUB_TOKEN"
#   log_error "boot.failed" "Config generation failed" '{"step":"envsubst"}'

AGENT_SERVICE="${DD_SERVICE:-anfrioespi-bot}"
AGENT_ENV="${DD_ENV:-development}"
AGENT_VERSION="${AGENT_VERSION:-1.0.0}"

_json_escape() {
  local str="$1"
  str="${str//\\/\\\\}"
  str="${str//\"/\\\"}"
  str="${str//$'\n'/\\n}"
  str="${str//$'\r'/\\r}"
  str="${str//$'\t'/\\t}"
  printf '%s' "$str"
}

log_event() {
  local level="$1"
  local event
  event="$(_json_escape "$2")"
  local message
  message="$(_json_escape "$3")"
  local data="$4"
  [ -z "$data" ] && data='{}'

  printf '{"timestamp":"%s","level":"%s","service":"%s","env":"%s","event":"%s","message":"%s","data":%s}\n' \
    "$(date -u +%Y-%m-%dT%H:%M:%S.000Z)" \
    "$level" \
    "$(_json_escape "$AGENT_SERVICE")" \
    "$(_json_escape "$AGENT_ENV")" \
    "$event" \
    "$message" \
    "$data"
}

log_info()  { log_event "info"  "$1" "$2" "$3"; }
log_warn()  { log_event "warn"  "$1" "$2" "$3"; }
log_error() { log_event "error" "$1" "$2" "$3"; }
