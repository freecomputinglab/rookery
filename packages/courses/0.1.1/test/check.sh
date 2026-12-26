#!/usr/bin/env bash
# Asserts on the rendered fixture's OUTPUT: the meetings table, a reading, the
# owner's prose after the block, the withdrawn marker, and that a sparse record
# omits its empty blocks.
set -euo pipefail
cd "$(dirname "$0")/.."
H=test/build/view.html
[ -f "$H" ] || { echo "FAIL: no $H — run 'just test' first"; exit 1; }

python3 - "$H" <<'PY'
import sys
h = open(sys.argv[1]).read()
fail = 0
def note(msg):
    global fail
    print("FAIL:", msg); fail = 1

def card(name):
    i = h.find('id="idea:%s"' % name)
    if i < 0:
        note("no card for %s" % name); return ""
    j = h.find('</figure>', i)
    return h[i:j]

full = card("nyu-1268-econ-ub-2-001")
if 'class="rookery-course-meetings"' not in full or "09:30–10:45" not in full or "Tisch 201" not in full:
    note("meetings table missing or incomplete")
if "smith2020" not in full or "pp. 1-20" not in full or "(required)" not in full:
    note("reading did not render id, locator and required")
if "Keynes, General Theory, ch. 3" not in full:
    note("free-text reading missing")
if "20%" not in full:
    note("assignment weight not shown as a percentage")
if not (0 < full.find("rookery-course-block") < full.find("s notes")):
    note("owner's notes not after the course block")
if "rookery-course-withdrawn" in full:
    note("live course marked withdrawn")
if "rookery-course-withdrawn" not in card("withdrawn-one"):
    note("withdrawn course not marked")
sparse = card("sparse")
for cls in ("meetings", "weeks", "assignments", "extra", "instructors"):
    if "rookery-course-" + cls in sparse:
        note("sparse course drew an empty %s block" % cls)
for needle in ("<h2>nyu</h2>", "<h3>Fall 2026</h3>", "<h3>Uncategorized</h3>"):
    if needle not in h:
        note("courses-table missing %s" % needle)
if "Mon/Wed 09:30–10:45" not in h:
    note("meeting summary missing")
if 'rookery-courses-row rookery-courses-withdrawn' not in h:
    note("withdrawn row not marked")
sys.exit(fail)
PY
echo "view OK"
