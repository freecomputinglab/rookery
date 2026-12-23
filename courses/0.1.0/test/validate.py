# Validates course JSON records against course.schema.json offline. The course
# schema $refs core's idea schema by its https $id, so the base schema is
# registered under that id instead of being fetched.
#
# usage: python3 validate.py BASE.schema.json KIND.schema.json INSTANCE.json...
# Prints one line per instance and exits 1 if any fails.
import json
import sys

from jsonschema import Draft202012Validator
from referencing import Registry, Resource

base_path, kind_path, *instance_paths = sys.argv[1:]
base = json.load(open(base_path))
kind = json.load(open(kind_path))
registry = Registry().with_resource(base["$id"], Resource.from_contents(base))
validator = Draft202012Validator(kind, registry=registry)

failed = 0
for path in instance_paths:
    errors = sorted(validator.iter_errors(json.load(open(path))), key=lambda e: list(e.path))
    if not errors:
        print(f"valid    {path}")
        continue
    failed = 1
    print(f"invalid  {path}")
    for e in errors:
        where = "/".join(str(p) for p in e.path) or "(top level)"
        print(f"  {where}: {e.message}")
sys.exit(failed)
