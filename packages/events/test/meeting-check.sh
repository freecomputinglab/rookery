#!/usr/bin/env bash
# Asserts on the rendered meeting fixture: the record, its rows, and that it
# sits above the prose.
set -euo pipefail
cd "$(dirname "$0")/.."
H=test/build/meeting-view.html
[ -f "$H" ] || { echo "FAIL: no $H — run 'just test' first"; exit 1; }

python3 - "$H" <<'PY'
import re, sys
h = open(sys.argv[1]).read()
fail = 0
def note(msg):
    global fail
    print("FAIL:", msg); fail = 1

def card(name):
    i = h.find('id="idea:%s"' % name)
    if i < 0:
        note("no card for %s" % name); return ""
    return h[i:h.find('</figure>', i)]

held = card("held")
m = re.search(r'<div class="event-fields-head">(.*?)</div>\s*<dl class="event-fields">(.*?)</dl>', held, re.S)
if not m:
    note("held: no record block")
else:
    if m.group(1) != "Meeting":
        note("held: head reads %r" % m.group(1))
    rows = {re.sub(r'<.*?>', '', k): re.sub(r'<.*?>', '', v).strip()
            for k, v in re.findall(r'<dt>(.*?)</dt>\s*<dd>(.*?)</dd>', m.group(2), re.S)}
    want = {"When": "10 September 2026, 16:00–17:00", "Where": "Room 201", "With": "Finale Doshi-Velez"}
    for k, v in want.items():
        if rows.get(k) != v:
            note("held: %s is %r, expected %r" % (k, rows.get(k), v))
    if "Who" in rows:
        note("held: the record says Who, not With")
if held.find("event-fields") > held.find("What was said"):
    note("held: record is not above the prose")
if '<ol class="timeline">' in held:
    note("held: a meeting drew a timeline rail")

if "event-fields" in card("bare"):
    note("bare: a meeting with no on: drew a record block")
sys.exit(fail)
PY
echo "meeting view OK"
