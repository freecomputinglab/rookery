#!/usr/bin/env bash
# Proves the public build holds none of the private RFDs. Reads build/html
# (internal) and build-public/html (public); `just build` and
# `just build-public` produce them. Pass other directories as $1 and $2.
set -euo pipefail
internal="${1:-build/html}"
public="${2:-build-public/html}"
# Copy of PRIVATE in content/_lib/rfd.typ.
PRIVATE=(21 48 52 60 63 107 116 241 532 576)
fail() { echo "check-silos: $1" >&2; exit 1; }
[ -d "$internal" ] || fail "$internal missing; run 'just build'"
[ -d "$public" ] || fail "$public missing; run 'just build-public'"
[ -f "$public/rfd/0001.html" ] || fail "$public/rfd/0001.html missing: public content is gone"
skipped=0
for n in "${PRIVATE[@]}"; do
  p=$(printf '%04d' "$n")
  [ -f "$internal/rfd/$p.html" ] || fail "$internal/rfd/$p.html missing from the internal build"
  [ ! -e "$public/rfd/$p.html" ] || fail "$public/rfd/$p.html exists in the public build"
  # Links are relative: `./0021.html` inside rfd/, `rfd/0021.html` elsewhere.
  hits=$(grep -rlE "href=\"[^\"]*$p\.html" "$public" || true)
  [ -z "$hits" ] || fail "RFD $p is linked from: $hits"
  hits=$(grep -rlE "rfd:$p([^0-9]|$)" "$public" || true)
  [ -z "$hits" ] || fail "id rfd:$p appears in: $hits"
  body="content/_lib/rfds/oxide/$p.body.typ"
  [ -f "$body" ] || fail "$body missing; run 'just import'"
  phrase=$(grep -vE '[][#*_$\\<@]' "$body" | awk 'NF >= 8 { for (i = 1; i <= 8; i++) printf "%s%s", $i, (i < 8 ? " " : ""); print ""; exit }' || true)
  if [ -z "$phrase" ]; then
    echo "check-silos: notice: no quotable line in $body; body check skipped for $p"
    skipped=$((skipped + 1))
  else
    hits=$(grep -rlF -- "$phrase" "$public" || true)
    [ -z "$hits" ] || fail "body of RFD $p leaks ('$phrase') in: $hits"
  fi
done
# The tag-prefix index page lists notes by id and href.
if [ -f "$public/rfd/index.html" ]; then
  for n in "${PRIVATE[@]}"; do
    p=$(printf '%04d' "$n")
    ! grep -qE "rfd/$p|rfd:$p([^0-9]|$)|$p\.html" "$public/rfd/index.html" || fail "rfd/index.html lists RFD $p"
  done
fi
echo "check-silos: ${#PRIVATE[@]} private RFDs absent from the public build (links, ids, bodies, index; $skipped body checks skipped)"
