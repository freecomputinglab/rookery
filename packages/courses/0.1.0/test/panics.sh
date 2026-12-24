#!/usr/bin/env bash
# A panic can only be shown by a compile that fails; one case per file.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p test/build
BAD=test/build/no-school.typ
cat > "$BAD" <<'TYP'
#import "/src/lib.typ": course
#import "@rookery/core:0.2.1": rookery
#show: rookery
#course((name: "x", data: (schemaVersion: 2, name: "No school")))
TYP
if OUT=$(typst compile --features html --root . --format html "$BAD" test/build/no-school.html 2>&1); then
  echo "FAIL: a record without a course-school tag compiled"
  exit 1
fi
echo "$OUT" | grep -q "@rookery/courses" || { echo "FAIL: panic does not name the package:"; echo "$OUT"; exit 1; }
echo "panics OK"
