#!/usr/bin/env bash
# Reads the built site: the index lists the RFDs, each RFD has a minted page,
# and a reference from one RFD to another resolves to a link.
set -euo pipefail
out="${1:-build/html}"
fail() { echo "check: $1" >&2; exit 1; }
[ -f "$out/index.html" ] || fail "$out/index.html missing; run 'just build'"
grep -q 'RFD 9001' "$out/index.html" || fail "index.html does not list RFD 9001"
[ -f "$out/rfd/9001.html" ] || fail "$out/rfd/9001.html missing"
[ -f "$out/rfd/9002.html" ] || fail "$out/rfd/9002.html missing"
grep -Eq 'href="[^"]*9001(\.html)?[^"]*"' "$out/rfd/9002.html" || fail "rfd/9002.html has no link to RFD 9001"
echo "example-rfd: index, minted pages and cross-references resolve"
