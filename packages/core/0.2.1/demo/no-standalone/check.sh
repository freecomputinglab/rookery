#!/usr/bin/env bash
# Asserts on this demo's OUTPUT: with `standalone-pages: false` no per-note
# page exists, links land in context, and hats keep their name unlinked.
# Run it through `just check`, which builds first.
set -euo pipefail
cd "$(dirname "$0")"
H=build/html
fail=0
note() { echo "FAIL: $*"; fail=1; }

# 1. No standalone pages, and no ideas index.
if [ -d "$H/ideas" ] && [ -n "$(find "$H/ideas" -name '*.html' -print -quit)" ]; then
  note "build/html/ideas/ holds an .html file"
fi

# 2. Nothing links to a standalone page, and the reference lands in context.
if grep -q 'href="ideas/' "$H/index.html"; then note "index.html links ideas/"; fi
if grep -q 'rheo-page:' "$H/index.html"; then note "index.html has an unresolved rheo-page: link"; fi
grep -q 'href="#' "$H/index.html" || note "index.html has no in-context href=\"#"

# 3. Hats show the name, but not as a link.
if grep -q 'data-rookery="label"><a' "$H/index.html"; then
  note "a hat's name is still a link"
fi
grep -q 'data-rookery="label-id"' "$H/index.html" || note "no hat name rendered"

exit $fail
