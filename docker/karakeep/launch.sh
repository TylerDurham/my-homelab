#!/usr/bin/env bash

set -euo pipefail

# --- logging ------------------------------------------------------------
if [[ -t 2 ]]; then
  LOG_RESET=$'\033[0m'
  LOG_BLUE=$'\033[34m'
  LOG_YELLOW=$'\033[33m'
  LOG_RED=$'\033[31m'
  LOG_PURPLE=$'\033[35m'
else
  LOG_RESET='' LOG_BLUE='' LOG_YELLOW='' LOG_RED='' LOG_PURPLE=''
fi

_log() { printf '%s[%s]%s %s\n' "$2" "$1" "$LOG_RESET" "${*:3}" >&2; }

info() { _log INFO "$LOG_BLUE" "$@"; }
debug() { [[ -n "${DEBUG:-}" ]] && _log DEBUG "$LOG_PURPLE" "$@" || true; }
warn() { _log WARN "$LOG_YELLOW" "$@"; }
error() { _log ERROR "$LOG_RED" "$@"; }
# -------------------------------------------------------------------------

usage() {
  cat <<EOF
Usage: ${0##*/} [-h] [-d]

Launch Karakeep via Docker Compose.

Options:
  -h, --help    Show this help message and exit
  -d, --down    Tear down the stack instead of starting it
EOF
}

# --- arguments -----------------------------------------------------------
ACTION="up"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -d|--down) ACTION="down" ;;
    *) error "Unknown option: $1"; usage >&2; exit 2 ;;
  esac
  shift
done
# -------------------------------------------------------------------------

cwd=$(cd "$(dirname "$0")" && pwd)
env_file="$cwd/.env"

if [[ ! -f "$env_file" ]]; then
  error "'$env_file' not found! Copy 'env.sample' to '$env_file' and fill in the values."
  exit 1
fi

info "Sourcing '$env_file'..."
# shellcheck disable=SC1090
source "$env_file"

if [[ "$ACTION" == "down" ]]; then
  info "Stopping Karakeep..."
  docker compose --project-directory "$cwd" down
else
  info "Starting Karakeep..."
  docker compose --project-directory "$cwd" up -d --force-recreate
fi