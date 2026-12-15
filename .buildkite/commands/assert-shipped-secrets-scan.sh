#!/bin/bash -eu

# DO NOT MERGE: validation-only, sourced by validate-shipped-secrets-scan.sh after it defines `run_scan BASELINE`.

fail() {
  echo "^^^ +++"
  echo "VALIDATION FAILED: $*" >&2
  exit 1
}

scan_with() {
  local baseline=$1 log=$2
  set +e
  run_scan "$baseline" 2>&1 | tee "$log"
  local status=${PIPESTATUS[0]}
  set -e
  return "$status"
}

mkdir -p validation
empty_baseline="$(mktemp)"
echo '[]' > "$empty_baseline"

echo "--- :x: Negative case: an empty baseline must block the build"
status=0
scan_with "$empty_baseline" validation/scan-empty-baseline.log || status=$?
[[ $status -eq 1 ]] || fail "expected exit 1 (unapproved findings) with an empty baseline, got $status"
grep -q 'UNAPPROVED  BareHexKey' validation/scan-empty-baseline.log || fail 'no BareHexKey finding: the pinned toolkit cannot see the Simperium key'
grep -q 'UNAPPROVED  URLWithCredentials' validation/scan-empty-baseline.log || fail 'no URLWithCredentials finding: the pinned toolkit cannot see the Sentry DSN'
echo 'Empty baseline blocked the build on BareHexKey and URLWithCredentials findings.'

echo "--- :white_check_mark: Real baseline must approve everything"
status=0
scan_with Scripts/secret-scan/baseline.yml validation/scan-baseline.log || status=$?
[[ $status -eq 0 ]] || fail "expected exit 0 with the real baseline, got $status"
grep -q ' 0 not in the baseline\.' validation/scan-baseline.log || fail 'summary line missing from the scan output'
grep -q '→ "[^"]*Products/' validation/scan-baseline.log || fail 'the archive was not scanned'
grep -q '→ "[^"]*Payload' validation/scan-baseline.log || fail 'the exported package was not scanned'

for digest in $(sed -n -E 's/^ *digest: *"?([0-9a-f]{16})"?/\1/p' Scripts/secret-scan/baseline.yml); do
  grep -q "approved .* $digest " validation/scan-baseline.log || fail "baseline digest $digest matched nothing in the build: stale approval"
done
echo 'Real baseline approved every finding, every approval matched, and both inputs were scanned.'
