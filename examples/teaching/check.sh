#!/usr/bin/env bash
# Reads the built site: the meeting feed names its attendees, the courses and
# their readings resolve, and a citation note carries its record.
set -euo pipefail
out="${1:-build/html}"
fail() { echo "check: $1" >&2; exit 1; }
feed="$out/tags/meeting.xml"
[ -f "$feed" ] || fail "$feed missing; run 'just build'"
if grep -q 'Meeting with ,' "$feed"; then
  fail "$feed has a feed item title with an empty attendee"
fi
grep -q 'Meeting with Ines Calder' "$feed" || fail "$feed has no 'Meeting with Ines Calder' item title"
for f in index courses readings meetings history; do
  [ -f "$out/$f.html" ] || fail "$out/$f.html missing; run 'just build'"
done
for f in kinds/course.xml kinds/event.xml calendars/event.ics calendars/meeting.ics; do
  [ -f "$out/$f" ] || fail "$out/$f missing"
done
grep -q 'Intro to Macroeconomics' "$out/courses.html" || fail "courses.html has no course block"
grep -q 'citation-fields' "$out/ideas/mankiw2019macro.html" || fail "mankiw2019macro.html has no bibliographic record"
echo "examples/teaching: feeds, courses and readings resolve"
