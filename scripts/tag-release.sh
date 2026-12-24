#!/usr/bin/env bash
# Tags package releases `<name>-<version>` on one commit, then asks before pushing.
# Usage: tag-release.sh [--rev REV] [--dry-run] TAG [TAG ...]
#   --rev      commit to tag (default main@origin; real releases tag main@origin,
#              the flag exists to check the script against an unmerged branch)
#   --dry-run  runs every check, prints the plan, and stops before tagging
# TAGs are processed in the order given, so list a dependency before its dependent.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
remote=origin
base=https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery
rev=main@origin
dry=
tags=()

while [ $# -gt 0 ]; do
  case $1 in
    --rev) rev=${2:?--rev needs a value}; shift 2 ;;
    --dry-run) dry=1; shift ;;
    -h | --help) sed -n '2,7p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown flag $1" >&2; exit 2 ;;
    *) tags+=("$1"); shift ;;
  esac
done
[ ${#tags[@]} -gt 0 ] || { echo "no TAG given" >&2; exit 2; }

manifest_field() { # <field>, reads the manifest on stdin
  sed -n "s/^$1 = \"\\([^\"]*\\)\".*/\\1/p" | head -n 1
}

released() { # <tag>
  [ "$(curl -s -o /dev/null -w '%{http_code}' "$base/$1/$1.tar.gz")" = 200 ]
}

# Every `@rookery/<dep>:<v>` import in the package's src/ and .marrow.typ, as `<dep>-<v>`.
rookery_imports() { # <commit> <dir>
  local file
  jj file list -r "$1" "$2/src" "$2/.marrow.typ" 2>/dev/null | while IFS= read -r file; do
    jj file show -r "$1" "$file"
  done | grep -o '@rookery/[a-z-]*:[0-9]*\.[0-9]*\.[0-9]*' | sed 's|^@rookery/||; s|:|-|' | sort -u || true
}

jj git fetch --remote "$remote"
commit=$(jj log -r "$rev" --no-graph -T 'commit_id ++ "\n"')
[ "$(printf '%s\n' "$commit" | grep -c .)" = 1 ] || { echo "$rev does not resolve to exactly one commit" >&2; exit 1; }

fail=()
planned=" "
for tag in "${tags[@]}"; do
  if [[ ! $tag =~ ^(.+)-([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
    fail+=("$tag: not <name>-<version>")
    continue
  fi
  name=${BASH_REMATCH[1]}
  dir=packages/$name/${BASH_REMATCH[2]}

  if manifest=$(jj file show -r "$commit" "$dir/typst.toml" 2>/dev/null); then
    [ "$(manifest_field name <<<"$manifest")" = "$name" ] &&
      [ "$(manifest_field version <<<"$manifest")" = "${BASH_REMATCH[2]}" ] ||
      fail+=("$tag: $dir/typst.toml does not declare $name ${BASH_REMATCH[2]}")
  else
    fail+=("$tag: $dir/typst.toml does not exist at $rev")
  fi

  [ -z "$(jj tag list "$tag" 2>/dev/null)" ] || fail+=("$tag: tag already exists locally")
  [ -z "$(git ls-remote --tags "$remote" "refs/tags/$tag")" ] || fail+=("$tag: tag already exists on $remote")
  ! released "$tag" || fail+=("$tag: already released at $base/$tag/$tag.tar.gz")

  while IFS= read -r dep; do
    [ "${dep%-*}" != "$name" ] || continue
    case $planned in *" $dep "*) continue ;; esac
    released "$dep" || fail+=("$tag: imports @rookery/${dep%-*}:${dep##*-}, which is unreleased; tag $dep before $tag")
  done < <(rookery_imports "$commit" "$dir")
  planned+="$tag "
done

if [ ${#fail[@]} -gt 0 ]; then
  printf '%s\n' "${fail[@]}" >&2
  exit 1
fi

desc=$(jj log -r "$commit" --no-graph -T 'description.first_line()')
for tag in "${tags[@]}"; do
  echo "$tag -> ${commit:0:12} ($desc)"
done
[ -z "$dry" ] || exit 0

for tag in "${tags[@]}"; do
  git tag -a "$tag" -m "$tag" "$commit"
done

read -rp "Push ${tags[*]} to $remote? [y/N] " answer
[ "$answer" = y ] || { echo "not pushed; push later with: git push $remote ${tags[*]}"; exit 0; }
git push "$remote" "${tags[@]}"
for tag in "${tags[@]}"; do
  echo "check: $base/$tag/$tag.tar.gz"
done
