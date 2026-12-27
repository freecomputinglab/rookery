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
if [ -f content/_lib/rfds/oxide.typ ]; then
  [ -f "$out/rfd/0001.html" ] || fail "$out/rfd/0001.html missing"
  linked=$(grep -lE 'href="\.\./rfd/0[0-9]{3}\.html"' "$out"/rfd/*.html | wc -l)
  [ "$linked" -ge 10 ] || fail "only $linked RFD pages link to another rfd/0 page, want at least 10"
  # A body's own labels are prefixed per RFD and live on the host page, so a
  # link from a minted page points at all.html.
  grep -lqE 'href="\.\./all\.html#r0[0-9]{3}-' "$out"/rfd/*.html || fail "no rfd page links to a prefixed in-page anchor"
fi
echo "examples/rfd: index, minted pages and cross-references resolve"
