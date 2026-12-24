#!/usr/bin/env bash
# Reads the built meeting feed: each item title names its attendees, so a
# `with:` reference in a title resolves to its target's name and not to nothing.
set -euo pipefail
feed="${1:-build/html/tags/meeting.xml}"
[ -f "$feed" ] || { echo "check: $feed missing; run 'just build'" >&2; exit 1; }
if grep -q 'Meeting with ,' "$feed"; then
    echo "check: $feed has a feed item title with an empty attendee" >&2
    exit 1
fi
grep -q 'Meeting with Ines Calder' "$feed" || {
    echo "check: $feed has no 'Meeting with Ines Calder' item title" >&2
    exit 1
}
echo "example feed: item titles resolve their attendees"
