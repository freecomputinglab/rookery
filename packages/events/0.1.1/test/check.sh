#!/usr/bin/env bash
# Asserts on the rendered fixture's OUTPUT: the block an `#event` draws.
set -euo pipefail
cd "$(dirname "$0")/.."
H=test/build/view.html
[ -f "$H" ] || { echo "FAIL: no $H — run 'just test' first"; exit 1; }

python3 - "$H" <<'PY'
import re, sys
h = open(sys.argv[1]).read()
blocks = re.findall(r'<dl class="event-fields">(.*?)</dl>', h, re.S)
if len(blocks) != 3:
    print(f"FAIL: expected 3 event blocks, found {len(blocks)}"); sys.exit(1)

def fields(b):
    return {re.sub(r'<.*?>', '', k): re.sub(r'<.*?>', '', v).strip()
            for k, v in re.findall(r'<dt>(.*?)</dt>\s*<dd>(.*?)</dd>', b, re.S)}

talk, days, weekly = (fields(b) for b in blocks)
want = [
    (talk, "When", "4 March 2027, 16:00–17:00"),
    (talk, "Where", "Room 201"),
    (days, "When", "10 June 2027 – 12 June 2027"),
    (weekly, "When", "4 March 2027, 09:30–10:45 Europe/Lisbon"),
    (weekly, "Repeats", "every week on mo, we until 10 December 2027"),
    (weekly, "Status", "tentative"),
]
bad = 0
for f, k, v in want:
    if f.get(k) != v:
        print(f"FAIL: {k}: expected {v!r}, got {f.get(k)!r}"); bad = 1
if "Who" not in talk:
    print("FAIL: talk has no Who row"); bad = 1
if "Status" in talk or "Repeats" in days:
    print("FAIL: a row appeared that the event did not ask for"); bad = 1
if h.index('event-fields') > h.index('Talk body.'):
    print("FAIL: block is not above the body"); bad = 1
sys.exit(bad)
PY
echo "check OK"
