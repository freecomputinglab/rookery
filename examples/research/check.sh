#!/usr/bin/env bash
# Reads the built site: the search index holds every note, the deck presents
# the six readings in publication order, and a citation note has its record.
set -euo pipefail
out="${1:-build/html}"
fail() { echo "check: $1" >&2; exit 1; }
index="$out/rookery/search/index.json"
[ -f "$index" ] || fail "$index missing; run 'just build'"
rows=$(python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1]))))' "$index")
[ "$rows" -eq 9 ] || fail "search index has $rows rows, want 9 (six citations, three ideas)"
[ -f "$out/ideas/bush1945.html" ] || fail "$out/ideas/bush1945.html missing"
grep -q 'citation-fields' "$out/ideas/bush1945.html" || fail "bush1945.html has no bibliographic record"
order=$(grep -o 'id="slip-idea:[a-z0-9]*"' "$out/deck.html" | sed 's/.*idea://; s/"//' | tr '\n' ' ')
want="bush1945 licklider1960 engelbart1962 nelson1965 kay1977 bernerslee1989 "
[ "$order" = "$want" ] || fail "deck slips are '$order', want '$want'"
echo "examples/research: index, citation notes and deck order resolve"
