#!/usr/bin/env bash
# Builds and publishes one @rookery package version to the releases bucket.
#
# A pushed tag `<name>-<version>` (e.g. core-0.2.0) publishes that package
# version and nothing else. It fails if `packages/<name>/<version>/typst.toml` does not
# exist or does not declare that name and version, and skips a version whose
# archive is already in the bucket. A manual run builds the newest version of
# every package into the current directory and publishes nothing. Any other
# push does nothing.
#
# Reads TANGLED_PIPELINE_KIND, TANGLED_REF_TYPE and TANGLED_REF_NAME, and for
# a publish AWS_* and R2_ENDPOINT. The archives are written to $OUT_DIR
# (default: the current directory).
set -euo pipefail

export AWS_DEFAULT_REGION=auto
OUT_DIR=${OUT_DIR:-$PWD}

manifest_field() { # <manifest> <field>
  sed -n "s/^$2 = \"\\([^\"]*\\)\".*/\\1/p" "$1" | head -n 1
}

# Tars <dir> into $OUT_DIR/<tag>.tar.gz and prints the archive path.
build() { # <dir> <tag>
  local dir=$1 tag=$2 archive paths
  if [ -f "$dir/package.json" ]; then
    (cd "$dir" && pnpm install --frozen-lockfile && pnpm run build) >&2
  elif grep -qE '^build:' "$dir/Justfile" 2>/dev/null; then
    (cd "$dir" && just build) >&2
  else
    echo "no build step for $tag: entrypoint ships straight from src/" >&2
  fi

  # Every package ships src/. A built package also ships dist/, which holds
  # only the JS bundle. `.marrow.typ` sits at the package root beside
  # typst.toml, because rheo looks for it at exactly `<package>/.marrow.typ`;
  # leaving it out fails silently, with the package minting none of its pages.
  # `if` rather than `[ -f ... ] && paths+=(...)`: under `set -e` the && form
  # exits the whole script when the file is absent.
  archive="$OUT_DIR/$tag.tar.gz"
  paths=(typst.toml)
  if [ -f "$dir/.marrow.typ" ]; then paths+=(.marrow.typ); fi
  paths+=(src/)
  if [ -d "$dir/dist" ]; then paths+=(dist/); fi
  tar -czf "$archive" -C "$dir" "${paths[@]}"
  echo "$archive"
}

# 0 = in the bucket, 1 = not there. Any other failure fails the run.
published() { # <key>
  local err
  if err=$(aws s3api head-object --bucket releases --key "$1" --endpoint-url "$R2_ENDPOINT" 2>&1 >/dev/null); then
    return 0
  fi
  case "$err" in
    *"Not Found"* | *404* | *NoSuchKey*) return 1 ;;
    *) echo "head-object failed for $1: $err" >&2; exit 1 ;;
  esac
}

publish_tag() { # <tag>
  local tag=$1 name version dir archive key
  if [[ ! $tag =~ ^(.+)-([0-9]+\.[0-9]+\.[0-9]+.*)$ ]]; then
    echo "tag $tag is not <name>-<version>" >&2
    exit 1
  fi
  name=${BASH_REMATCH[1]}
  version=${BASH_REMATCH[2]}
  dir="packages/$name/$version"
  if [ ! -f "$dir/typst.toml" ]; then
    echo "tag $tag names $dir/typst.toml, which does not exist" >&2
    exit 1
  fi
  if [ "$(manifest_field "$dir/typst.toml" name)" != "$name" ] ||
    [ "$(manifest_field "$dir/typst.toml" version)" != "$version" ]; then
    echo "$dir/typst.toml does not declare $name $version" >&2
    exit 1
  fi

  key="tangled/fcl.ohrg.org/rookery/${tag}/${tag}.tar.gz"
  if published "$key"; then
    echo "skip: $tag already released"
    return
  fi
  echo "build: $name $version"
  archive=$(build "$dir" "$tag")
  aws s3 cp "$archive" "s3://releases/${key}" --endpoint-url "$R2_ENDPOINT"
  rm "$archive"
}

build_newest() {
  local pkg dir tag
  for pkg in packages/*/; do
    pkg=${pkg%/}
    dir=$(ls -d "$pkg"/[0-9]*/ 2>/dev/null | sed 's|/$||' | sort -V | tail -n 1 || true)
    [ -n "$dir" ] && [ -f "$dir/typst.toml" ] || continue
    tag="${pkg#packages/}-$(manifest_field "$dir/typst.toml" version)"
    echo "build only: $tag"
    build "$dir" "$tag" >/dev/null
  done
}

case "${TANGLED_PIPELINE_KIND:-}" in
  manual) build_newest ;;
  push)
    if [ "${TANGLED_REF_TYPE:-}" != tag ]; then
      echo "push to ${TANGLED_REF_TYPE:-?} ${TANGLED_REF_NAME:-?}, not a tag: skip"
    else
      publish_tag "${TANGLED_REF_NAME:?}"
    fi
    ;;
  *) echo "unsupported TANGLED_PIPELINE_KIND '${TANGLED_PIPELINE_KIND:-}': skip" ;;
esac
