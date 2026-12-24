#!/usr/bin/env python3
"""Checks every package's schema.json and the JSON instances it governs.

  validate_schemas.py [PATH...]

For the newest version of every package: checks `schema.json` (valid draft
2020-12, `$id` at its fixed URL, every `x-rookery` kind declared and defined),
then validates each `test/fixtures/*.json` and each event array emitted by
`test/events.typ` (a `<rookery-events>` beacon). Each PATH is an extra instance:
a `.json` file, or a directory whose `*.json` files are each one instance,
such as a site's `api/ideas/`.

An instance is a core idea plus each of its kinds: it must satisfy
`allOf(core $ref, kind $ref...)`. Schemas resolve from one in-memory registry
keyed by `$id`; nothing is fetched. Exits 1 on any failure.
"""
import json
import os
import subprocess
import sys
from pathlib import Path

from jsonschema import Draft202012Validator
from referencing import Registry, Resource

ROOT = Path(__file__).resolve().parent.parent
PKGS = ROOT / "packages"
sys.path.insert(0, str(Path(__file__).resolve().parent))
from versions import newest, packages  # noqa: E402

BASE = "https://tangled.org/fcl.ohrg.org/rookery"
failed = 0


def report(ok, label, errors=()):
    global failed
    print(f"{'valid  ' if ok else 'invalid'}  {label}")
    if not ok:
        failed = 1
        for e in errors:
            print(f"  {e}")


def check_schema(pkg, ver, schema):
    errors = []
    try:
        Draft202012Validator.check_schema(schema)
    except Exception as e:  # SchemaError
        errors.append(f"not a valid 2020-12 schema: {e.message}")
    want = f"{BASE}/{pkg}/{ver}/schema.json"
    if schema.get("$id") != want:
        errors.append(f"$id is {schema.get('$id')!r}, want {want!r}")
    for name, spec in schema.get("x-rookery", {}).get("kinds", {}).items():
        if not isinstance(spec.get("tag"), str):
            errors.append(f"kind {name}: tag must be a string")
        if name not in schema.get("$defs", {}):
            errors.append(f"kind {name}: no $defs/{name}")
        std = spec.get("standard")
        if std is not None and not all(isinstance(std.get(k), str) for k in ("name", "uri")):
            errors.append(f"kind {name}: standard needs string name and uri")
    return errors


def scratch_cache_env():
    """Environment whose typst package cache resolves @rookery to this checkout."""
    cache = subprocess.run(
        [str(ROOT / "scripts/scratch-cache.sh")],
        capture_output=True, text=True, check=True,
    ).stdout.strip()
    return {**os.environ, "XDG_CACHE_HOME": cache}


def query_events(pkg_dir):
    out = subprocess.run(
        ["typst", "query", "--features", "html", "--target", "html",
         "--root", str(pkg_dir), str(pkg_dir / "test/events.typ"),
         "<rookery-events>", "--field", "value", "--one"],
        capture_output=True, text=True, env=scratch_cache_env(),
    )
    if out.returncode != 0:
        return None, out.stderr.strip().splitlines()
    return json.loads(out.stdout), []


def validate(registry, instance, label):
    if not isinstance(instance, dict) or "$schema" not in instance:
        return report(False, label, ["no $schema"])
    refs = [instance["$schema"]] + list(instance.get("kinds", []))
    known = {r for r in refs if r.split("#")[0] in registered}
    if len(known) != len(set(refs)):
        missing = sorted(set(refs) - known)
        return report(False, label, [f"unregistered schema: {m}" for m in missing])
    validator = Draft202012Validator({"allOf": [{"$ref": r} for r in refs]}, registry=registry)
    errors = sorted(validator.iter_errors(instance), key=lambda e: list(e.path))
    report(not errors, label, [
        f"{'/'.join(str(p) for p in e.path) or '(top level)'}: {e.message}" for e in errors
    ])


def load(path):
    try:
        return json.loads(Path(path).read_text()), None
    except Exception as e:
        return None, str(e)


pkgs = packages()
registry = Registry()
registered = set()
newest_dirs = []
for pkg in sorted(pkgs):
    ver = newest(pkgs, pkg)
    d = PKGS / pkg / ver
    f = d / "schema.json"
    if not f.exists():
        continue
    schema, err = load(f)
    if err:
        report(False, f"{pkg}/{ver}/schema.json", [err])
        continue
    report(not (errs := check_schema(pkg, ver, schema)), f"{pkg}/{ver}/schema.json", errs)
    if "$id" in schema:
        registry = registry.with_resource(schema["$id"], Resource.from_contents(schema))
        registered.add(schema["$id"])
    newest_dirs.append((pkg, ver, d))

for pkg, ver, d in newest_dirs:
    for f in sorted((d / "test/fixtures").glob("*.json")):
        inst, err = load(f)
        label = str(f.relative_to(ROOT))
        report(False, label, [err]) if err else validate(registry, inst, label)
    if (d / "test/events.typ").exists():
        events, errs = query_events(d)
        label = f"{pkg}/{ver}/test/events.typ"
        if events is None:
            report(False, label, errs)
            continue
        if not events:
            report(False, label, ["emitted no events"])
        for i, ev in enumerate(events):
            validate(registry, ev, f"{label} [{ev.get('name', i)}]")

for arg in sys.argv[1:]:
    p = Path(arg)
    files = sorted(p.rglob("*.json")) if p.is_dir() else [p]
    for f in files:
        inst, err = load(f)
        report(False, str(f), [err]) if err else validate(registry, inst, str(f))

sys.exit(failed)
