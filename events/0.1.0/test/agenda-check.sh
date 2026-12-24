#!/usr/bin/env bash
# Asserts on the rendered agenda: one heading per day, rows in order, past marked.
set -euo pipefail
cd "$(dirname "$0")/.."
H=test/build/agenda.html
[ -f "$H" ] || { echo "FAIL: no $H — run 'just test' first"; exit 1; }

python3 - "$H" <<'PY'
import re, sys
h = open(sys.argv[1]).read()
strip = lambda s: re.sub(r'<.*?>', '', s).strip()
days = re.findall(r'<section class="agenda-day([^"]*)">\s*<h3 class="agenda-date">(.*?)</h3>(.*?)</section>', h, re.S)
got = []
for cls, date, body in days:
    for rcls, row in re.findall(r'<li class="agenda-row ([^"]*)">(.*?)</li>', body, re.S):
        cells = [strip(c) for c in re.findall(r'<span class="agenda-[a-z]+">(.*?)</span>', row, re.S)]
        # A meeting's title is whatever the event converter makes of it; the
        # agenda only has to show it, so the row is matched on its first word.
        if cells[1].startswith("Meeting"): cells[1] = "Meeting"
        got.append((date, "agenda-past" in rcls, *cells))
want = [
    ("Monday 1 March 2027", True, "09:30–10:45", "Lecture", "Room 201"),
    ("Tuesday 2 March 2027", False, "16:00–17:00", "Meeting"),
    ("Monday 8 March 2027", False, "09:30–10:45", "Lecture", "Room 201"),
    ("Monday 8 March 2027", False, "due 17:00", "Essay"),
]
if got != want:
    print("FAIL: agenda rows")
    for g in got: print("  got ", g)
    for w in want: print("  want", w)
    sys.exit(1)
if 'href' not in h.split('class="agenda"', 1)[1]:
    print("FAIL: rows do not link to their notes"); sys.exit(1)
PY
echo "agenda check OK"
