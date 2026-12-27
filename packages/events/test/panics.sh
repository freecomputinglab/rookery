#!/usr/bin/env sh
# Proves a panic where Typst has no `try`/`catch`: a case can only be shown to
# panic by a compile that fails. One case per file.
set -e

expect_panic() {   # $1 = file, $2 = substring the message must contain
  if out=$(typst compile --features html --root . --format pdf "$1" /dev/null 2>&1); then
    echo "FAIL: $1 compiled, expected a panic"; exit 1
  fi
  case "$out" in *"$2"*) ;; *) echo "FAIL: $1 panicked without '$2':"; echo "$out"; exit 1;; esac
}

expect_panic test/panic-every-fortnight.typ "every"
expect_panic test/panic-until-and-count.typ "at most one"
expect_panic test/panic-bad-shorthand.typ "repeat"
expect_panic test/panic-date-hours.typ "whole days"
expect_panic test/panic-no-start.typ 'needs a `start`'
expect_panic test/panic-bad-status.typ "status"
expect_panic test/panic-bad-zone.typ "zone"
expect_panic test/panic-no-created.typ 'no `created`'
expect_panic test/panic-meeting-with-no-on.typ 'needs `on:`'
expect_panic test/panic-meeting-timeline.typ 'dated(meeting)'
expect_panic test/panic-by-set-position.typ '`bySetPosition` in a recurrence rule'
expect_panic test/panic-nth-day.typ '`nthOfPeriod` in `byDay`'
