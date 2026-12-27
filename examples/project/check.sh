#!/usr/bin/env bash
# Reads the built site: the submission epic and the call appear in the todo
# table, the meetings and the deck resolve.
set -euo pipefail
out="${1:-build/html}"
fail() { echo "check: $1" >&2; exit 1; }
for f in index work calls meetings history board deck; do
  [ -f "$out/$f.html" ] || fail "$out/$f.html missing; run 'just build'"
done
grep -q 'Submit to the conference' "$out/index.html" || fail "index.html has no submission todo"
grep -q 'Hypertext Conference' "$out/calls.html" || fail "calls.html has no venue"
grep -q 'id="slip-idea:submission"' "$out/deck.html" || fail "deck.html has no slip for the submission epic"
grep -q 'Meeting with.*Dr Amara Osei' "$out/meetings.html" || fail "meetings.html has a meeting whose attendee does not resolve"
index="$out/rookery/search/index.json"
[ -f "$index" ] || fail "$index missing"
echo "examples/project: todos, call, meetings and deck resolve"
