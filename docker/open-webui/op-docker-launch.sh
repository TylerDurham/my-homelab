#!/usr/bin/env bash

set -euo pipefail

# Run from the stack directory so .op-env-id and the compose file are found
cd "$(dirname "${BASH_SOURCE[0]}")"

readonly ID_FILE=.op-env-id # gitignored; used when no argument is passed

usage() { echo "usage: $(basename "$0") [op-environment-id]  (default: contents of $ID_FILE)" >&2; }

if [[ $# -gt 1 ]]; then
  usage
  exit 1
fi

OP_ENV_ID=${1:-}
if [[ -z "$OP_ENV_ID" && -r "$ID_FILE" ]]; then
  OP_ENV_ID="$(<"$ID_FILE")"
fi
if [[ -z "$OP_ENV_ID" ]]; then
  echo "error: no 1Password environment ID passed or found in $ID_FILE" >&2
  usage
  exit 1
fi

readonly OP_ENV_ID

# Load the token file so we can connect as the service account
token_file="/etc/op/$OP_ENV_ID.token"
if [[ ! -r "$token_file" ]]; then
  echo "error: token file '$token_file' not found or not readable" >&2
  exit 1
fi
export OP_SERVICE_ACCOUNT_TOKEN="$(<"$token_file")"

op whoami                        # should show the service account
op environment read "$OP_ENV_ID" >/dev/null # verify access without printing secrets

# launch docker using environment from op
exec op run --environment "$OP_ENV_ID" -- docker compose up -d --force-recreate

