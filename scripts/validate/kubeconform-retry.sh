#!/usr/bin/env bash
# kubeconform-retry.sh — run kubeconform on stdin, retrying failed schema downloads.
#
# A download error (not a 404) makes kubeconform stop at that schema location
# and report statusError, even when a later location has the schema. CI hits this
# on raw.githubusercontent.com. Downloaded schemas are cached, so a retry only
# requests the missing ones.
#
# Usage:
#   helm template ... | kubeconform-retry.sh <kubeconform args, incl. -output json>
#
# Prints the last attempt's output and exits with its code.
#
# KUBECONFORM_RETRY_DELAY  seconds before the first retry, tripled after each (default 15)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh"

require_command kubeconform "install: brew install kubeconform"

MAX_ATTEMPTS=3
delay="${KUBECONFORM_RETRY_DELAY:-15}"

manifests=$(mktemp)
output=$(mktemp)
trap 'rm -f "$manifests" "$output"' EXIT

cat > "$manifests"

attempt=1
while :; do
    rc=0
    kubeconform "$@" < "$manifests" > "$output" || rc=$?
    if [ "$attempt" -ge "$MAX_ATTEMPTS" ] || ! grep -q 'downloading schema at' "$output"; then
        break
    fi
    warn "schema download failed (attempt $attempt/$MAX_ATTEMPTS), retrying in ${delay}s"
    sleep "$delay"
    delay=$((delay * 3))
    attempt=$((attempt + 1))
done

cat "$output"
exit "$rc"
