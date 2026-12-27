#!/usr/bin/env sh
# Proves a panic where Typst has no `try`/`catch`: a case can only be shown
# to panic by a compile that fails. One case per file — a panic aborts the
# whole compile, so a second case in the same file would never run.
set -e

expect_panic() {   # $1 = file, $2 = substring the message must contain, rest = extra typst args
  file=$1; want=$2; shift 2
  if out=$(typst compile --features html --root . --format pdf "$@" "$file" /dev/null 2>&1); then
    echo "FAIL: $file compiled, expected a panic"; exit 1
  fi
  case "$out" in *"$want"*) ;; *) echo "FAIL: $file panicked without '$want':"; echo "$out"; exit 1;; esac
}

expect_panic test/panic-descends-type.typ "descends"
expect_panic test/panic-descends-cycle.typ "descends cycle"
expect_panic test/panic-date-from-json.typ "cannot parse date"
expect_panic test/panic-from-json-positional.typ "idea-from-json takes no positional"
expect_panic test/panic-kind-tag.typ "is missing its tag"
expect_panic test/panic-kind-name.typ "is not listed"
expect_panic test/panic-idea-source-calendar.typ "idea-source"
expect_panic test/panic-silos-unmatched.typ "matches no silo" --input rookery-silo=public
expect_panic test/panic-silos-unbound.typ "minted without silos" --input rookery-silo=public
expect_panic test/panic-boundary-error.typ "references excluded note" --input rookery-exclude=secret --input rookery-boundary=error
expect_panic test/panic-boundary-href.typ "#idea-href references excluded note" --input rookery-exclude=secret --input rookery-boundary=error
expect_panic test/panic-boundary-window.typ "#window references excluded note" --input rookery-exclude=secret --input rookery-boundary=error
expect_panic test/panic-boundary-body.typ "#idea-body references excluded note" --input rookery-exclude=secret --input rookery-boundary=error
expect_panic test/panic-boundary-error.typ "rookery-boundary must be" --input rookery-exclude=secret --input rookery-boundary=warn
