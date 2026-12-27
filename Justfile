build:
    #!/usr/bin/env bash
    set -euo pipefail
    find . -mindepth 2 -name Justfile -printf '%h\n' | while read -r dir; do
        echo "==> $dir"
        (cd "$dir" && just)
    done

# A Typst import spec has to be a literal, so `@rookery/<pkg>:<x.y.z>` is written
# out by hand in every readme, every doc comment, every `.marrow.typ` and every
# cross-package import — and nothing but this recipe checks any of them against
# the manifest that defines the version. CI derives the release tag from
# `typst.toml`, so a version directory cut by copying and bumping only the
# manifest publishes a package whose own marrow imports its PREDECESSOR: it
# resolves to the old code where that is installed and fails outright where it
# is not.
#
# Three rules here, then `scripts/versions.py check` enforces the range policy
# (every pin in a newest directory sits inside its declared
# `[tool.rookery.requires]` range, every import has a range, and a package's
# closure holds one version of each package):
#   - a spec naming its OWN package must name the version its manifest declares;
#   - a spec naming ANOTHER package THAT IS HERE must name a version that exists;
#   - `packages/<name>/<version>/` is the layout (CLAUDE.md), so the directory must match.
#
# The second rule is deliberately scoped to packages present in the tree. A
# branch can hold one package without the siblings its readme points readers
# to, and a spec naming a package that is not here at all is unverifiable
# rather than wrong — so it prints and does not fail. A package that IS here at
# a DIFFERENT version is the drift this rule exists to catch, and still fails.
#
# Hidden files are searched on purpose: `.marrow.typ` carries the import that
# mints every page, and it is the one place a stale spec silently produces no
# output at all. `grep -r` reads dotfiles by default, so this needs no flag for
# them.
#
# This recipe uses `grep` and `sed` rather than `rg` because `rg` is not on
# the CI runner image, and a lint that only runs on the author's machine is
# not a lint.
check-versions:
    #!/usr/bin/env bash
    set -euo pipefail
    fail=0
    cd packages
    for manifest in */*/typst.toml; do
        dir="${manifest%/typst.toml}"
        name=$(sed -n 's/^name = "\([^"]*\)".*/\1/p' "$manifest")
        version=$(sed -n 's/^version = "\([^"]*\)".*/\1/p' "$manifest")
        if [ "$dir" != "$name/$version" ]; then
            echo "$manifest: declares $name $version but lives at $dir/"
            fail=1
        fi
        while IFS=: read -r file line rest; do
            read -r pkg ver <<<"$rest"
            if [ "$pkg" = "$name" ]; then
                if [ "$ver" != "$version" ]; then
                    echo "$file:$line: @rookery/$pkg:$ver, but $manifest declares $version"
                    fail=1
                fi
            elif [ ! -d "$pkg" ]; then
                echo "$file:$line: @rookery/$pkg:$ver — $pkg/ is not in this repo, spec not checked"
            elif [ ! -d "$pkg/$ver" ]; then
                echo "$file:$line: @rookery/$pkg:$ver, but $pkg/$ver/ is not in this repo"
                fail=1
            fi
        # `grep -o` prints ONE match per output line, so each line is exactly
        # `path:line:@rookery/pkg:x.y.z` and the `sed` turns the `:@rookery/pkg:` in the
        # middle into `:pkg ` — giving `path:line:pkg x.y.z`, which is what the
        # `IFS=:` read above splits. Not `/g`: there is only ever one.
        #
        # `{ grep || true; }` INSIDE the braces, not after the pipeline: grep exits
        # 1 when a package contains no spec at all (which is legal — a pure-CSS
        # package could), and `set -o pipefail` above would take that as failure.
        done < <({ grep -rEon --binary-files=without-match \
            --exclude-dir=dist --exclude-dir=node_modules \
            --exclude-dir=.direnv --exclude-dir=build \
            '@rookery/[a-z-]+:[0-9]+\.[0-9]+\.[0-9]+' "$dir" || true; } \
            | sed 's|:@rookery/\([a-z-]*\):|:\1 |')
    done
    if [ "$fail" -ne 0 ]; then
        echo "check-versions: FAILED"
        exit 1
    fi
    echo "check-versions OK across $(ls -d */*/typst.toml | wc -l) manifests"
    python3 ../scripts/versions.py check

# Real-engine tests, across WebKit (the Safari engine), Chromium and Gecko.
# One runner per file under a package's `test/browser/`, so a package adds a
# suite by adding a file and nothing here changes. Only each package's newest
# version runs, as CI checks only the newest. Needs the root devShell for
# the browser builds; every `just test` in this repo stays runnable without it.
#
# The suites assert against a package's BUILT demo, so run that package's
# `just check` first — each suite says so by name if the build is missing.
browser:
    #!/usr/bin/env bash
    # Runs every suite before failing, then names each one that failed.
    set -euo pipefail
    shopt -s nullglob
    found=0
    failed=()
    cd packages
    for pkg in */; do
        pkg="${pkg%/}"
        versions=("$pkg"/[0-9]*/)
        [ "${#versions[@]}" -gt 0 ] || continue
        newest=$(printf '%s\n' "${versions[@]}" | sed 's#/$##' | sort -V | tail -n 1)
        for f in "$newest"/test/browser/*.mjs; do
            echo "==> $f"
            if ! node "$f"; then
                failed+=("$f")
            fi
            found=1
        done
    done
    if [ "${#failed[@]}" -gt 0 ]; then
        echo "browser: ${#failed[@]} suite(s) failed:" >&2
        printf '  %s\n' "${failed[@]}" >&2
        exit 1
    fi
    if [ "$found" -eq 0 ]; then
        echo "browser: no suites yet — nothing to run"
    fi

# Points Typst's `@rookery` namespace at this checkout's generated view
# (scripts/namespace-view.sh), as CI does, so every package resolves by its
# declared `<name>/<version>`. The view names versions, so a bump needs this
# re-run (or any recipe that runs namespace-view.sh). Refuses to replace
# a real directory that holds anything but dangling links; move it aside first.
# Refuses to run from a birds flight, whose directory does not outlive it.
link-cache:
    #!/usr/bin/env bash
    set -euo pipefail
    case "$PWD" in
        */.birds/workspaces/*)
            echo "link-cache: run this from the main checkout, not a birds flight ($PWD is deleted when the flight lands)" >&2
            exit 1
            ;;
    esac
    cache="${XDG_CACHE_HOME:-$HOME/.cache}/typst/packages"
    target="$cache/rookery"
    mkdir -p "$cache"
    if [ -L "$target" ]; then
        rm "$target"
    elif [ -d "$target" ]; then
        if find "$target" -mindepth 1 \( -type f -o \( -type l -exec test -e {} \; \) \) -print -quit | grep -q .; then
            echo "link-cache: $target holds real packages or live links; move it aside first" >&2
            exit 1
        fi
        rm -rf "$target"
    fi
    view=$(scripts/namespace-view.sh)
    ln -s "$view" "$target"
    echo "link-cache: $target -> $view"

# Cuts `<pkg>/<new>/` from `<pkg>/<old>/`, then cascades through the packages
# that depend on it (scripts/versions.py, CLAUDE.md "Versioning"): each
# dependent whose newest `[tool.rookery.requires]` range admits the new version
# gets a patch release of its own with its exact pins moved, and so on up the
# graph. A dependent whose range excludes the new version is left alone and
# named in a notice. `--dry-run` prints the plan and touches nothing.
#
# The OLD directories are never touched: a release tag is cut per manifest, and
# an edit to an already-released directory can never be published again.
bump PKG OLD NEW *FLAGS:
    python3 scripts/versions.py bump {{PKG}} {{OLD}} {{NEW}} {{FLAGS}}
    @case " {{FLAGS}} " in *" --dry-run "*) ;; *) just check-versions ;; esac

# Tags each `<name>-<version>` on main@origin, in the order given, after
# checking its manifest, existing tags and releases, and that every
# `@rookery/` import is already released or tagged earlier in the same run;
# then asks before pushing. `--dry-run` prints the plan and tags nothing.
# List a dependency before its dependent.
tag-release *args:
    scripts/tag-release.sh {{args}}

# Checks every package's newest schema.json, test/fixtures/*.json and the
# events emitted by test/events.typ, plus any extra instance PATHS (a .json
# file or a directory of them, e.g. a site's api/ideas/). Needs nix on first
# run; not part of any test recipe.
validate-schemas *paths:
    nix shell --impure --expr 'with import <nixpkgs> {}; python3.withPackages (p: [p.jsonschema p.referencing])' -c python3 -B scripts/validate_schemas.py {{paths}}

# Builds or serves one project under `examples/`. `compile` is `just build` in
# that project, including its check.sh; `serve` is its `just watch`, which
# rebuilds on change and opens the site in a browser (rheo has no `serve`
# subcommand; `rheo watch --open` is the live server).
example X MODE:
    #!/usr/bin/env bash
    set -euo pipefail
    dir="examples/{{X}}"
    if [ ! -f "$dir/Justfile" ]; then
        echo "example: no project '{{X}}'; choose one of: $(find examples -mindepth 2 -maxdepth 2 -name Justfile -printf '%h\n' | sed 's|^examples/||' | sort | paste -sd' ')" >&2
        exit 1
    fi
    case "{{MODE}}" in
        serve) recipe=watch ;;
        compile) recipe=build ;;
        *) echo "example: mode must be 'serve' or 'compile', not '{{MODE}}'" >&2; exit 1 ;;
    esac
    cd "$dir" && just "$recipe"
