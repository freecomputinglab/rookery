#!/usr/bin/env python3
"""Version policy for the @rookery packages (CLAUDE.md, "Versioning").

  versions.py check   policy checks behind `just check-versions` (each package
                      under packages/, and site/ and each project under examples/
                      loading one core each)
  versions.py bump PKG [--minor] [--dry-run]
                      move PKG to its next patch version (x.y.z+1), or with
                      --minor to x.y+1.0 and its dependents' ranges with it

Each package is one directory, `packages/<name>/`, at the version its
`typst.toml` declares.

A package's manifest declares, per rookery package its src/ imports:

    [tool.rookery.requires]
    core = ">=0.2.0, <0.3.0"

Typst imports are exact, so the source pins one version; the range says which
versions that pin may move to without a review.
"""
import json
import re
import subprocess
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PKGS = ROOT / "packages"
SPEC = re.compile(r"@rookery/([a-z-]+):(\d+\.\d+\.\d+)")
SKIP_DIRS = {"dist", "node_modules", ".direnv", "build", "target"}


def vkey(v):
    return tuple(int(x) for x in v.split("."))


def satisfies(version, rng):
    """`>=a.b.c, <d.e.f` style comparators, comma separated."""
    for part in rng.split(","):
        m = re.fullmatch(r"\s*(>=|<=|>|<|==|=)\s*(\d+\.\d+\.\d+)\s*", part)
        if not m:
            raise ValueError(f"unparseable range {rng!r}")
        op, bound = m.group(1), vkey(m.group(2))
        v = vkey(version)
        ok = {">=": v >= bound, "<=": v <= bound, ">": v > bound,
              "<": v < bound, "==": v == bound, "=": v == bound}[op]
        if not ok:
            return False
    return True


def packages():
    """name -> [version], the one version each package's manifest declares."""
    return {m.parent.name: [manifest(m.parent.name)["package"]["version"]]
            for m in sorted(PKGS.glob("*/typst.toml"))}


def manifest(pkg):
    return tomllib.loads((PKGS / pkg / "typst.toml").read_text())


def requires(pkg, ver):
    return manifest(pkg).get("tool", {}).get("rookery", {}).get("requires", {})


def text_files(d):
    for p in d.rglob("*"):
        if p.is_file() and not (set(p.relative_to(d).parts) & SKIP_DIRS):
            try:
                p.read_text()
            except UnicodeDecodeError:
                continue
            yield p


def src_imports(pkg, ver):
    """{other package: {pinned versions}} for `#import "@rookery/x:v"` lines in
    src/ and .marrow.typ, leaving out the package's own name."""
    out = {}
    d = PKGS / pkg
    files = list((d / "src").rglob("*.typ")) + [d / ".marrow.typ"]
    for f in files:
        if not f.is_file():
            continue
        for line in f.read_text().splitlines():
            if re.match(r'\s*#?\s*(let\s+.*=\s*)?import\s+"@rookery/', line) and not line.lstrip().startswith("//"):
                for name, v in SPEC.findall(line):
                    if name != pkg:
                        out.setdefault(name, set()).add(v)
    return out


def newest(pkgs, pkg):
    return pkgs[pkg][-1]


def pnpm_pin_failures(pkgs):
    """Packages whose `packageManager` pnpm pin differs from the shell's pnpm.

    The devShells stop pnpm from switching to the pinned version, so the pin and
    the shell's pnpm are two numbers that must be kept equal by hand.
    """
    pins = []
    for pkg in pkgs:
        f = PKGS / pkg / "package.json"
        if not f.is_file():
            continue
        m = re.fullmatch(r"pnpm@(\S+)", json.loads(f.read_text()).get("packageManager", ""))
        if m:
            pins.append((f, m.group(1)))
    if not pins:
        return []
    try:
        shell = subprocess.run(["pnpm", "--version"], capture_output=True, text=True, check=True).stdout.strip()
    except (FileNotFoundError, subprocess.CalledProcessError):
        print("note: pnpm not on PATH; skipping the packageManager pin check")
        return []
    return [
        f"{f.relative_to(ROOT)}: packageManager pins pnpm@{pin} but the shell's pnpm is {shell}; "
        f"set packageManager to pnpm@{shell} and run pnpm install"
        for f, pin in pins if pin != shell
    ]


def consumers():
    """Consumer trees, repo-relative: site and each project directly under
    examples/."""
    out = ["site"]
    if (ROOT / "examples").is_dir():
        out += [f"examples/{d.name}" for d in sorted((ROOT / "examples").iterdir()) if d.is_dir()]
    return out


def consumer_pins(tree):
    """{(name, version): first file pinning it} over a consumer's .typ files."""
    out = {}
    for f in sorted(text_files(ROOT / tree)):
        if f.suffix != ".typ":
            continue
        for name, v in SPEC.findall(f.read_text()):
            out.setdefault((name, v), f)
    return out


def consumer_failures(pkgs):
    """A consumer that pins packages importing different cores loads two cores
    and rheo fails with an asset path collision on core.css."""
    fail = []
    for tree in consumers():
        cores = {}
        for (name, v), f in consumer_pins(tree).items():
            if v not in pkgs.get(name, []):
                fail.append(f"{f.relative_to(ROOT)}: pins {name}:{v}, which is not in this repo")
                continue
            vs = {v} if name == "core" else src_imports(name, v).get("core", set())
            for cv in vs:
                cores.setdefault(cv, f)
        if len(cores) > 1:
            parts = ", ".join(f"core {cv} (via {f.relative_to(ROOT)})" for cv, f in sorted(cores.items(), key=lambda kv: vkey(kv[0])))
            fail.append(f"{tree}/: loads more than one core: {parts}; want exactly one")
    return fail


def check():
    pkgs = packages()
    fail = []
    warn = []
    for pkg in pkgs:
        ver = newest(pkgs, pkg)
        req = requires(pkg, ver)
        imps = src_imports(pkg, ver)
        for dep in imps:
            if dep not in req:
                fail.append(f"{pkg}/{ver}: imports @rookery/{dep} but declares no [tool.rookery.requires] range for it")
        for dep in req:
            if dep not in imps:
                fail.append(f"{pkg}/{ver}: declares a range for {dep} but src/ never imports it")
        # Every exact pin to another package, wherever it is written.
        for f in text_files(PKGS / pkg):
            for n, (name, v) in enumerate(
                    ((m.group(1), m.group(2)) for line in f.read_text().splitlines() for m in SPEC.finditer(line)), 1):
                if name == pkg:
                    continue
                if name not in req:
                    if name in pkgs and v != newest(pkgs, name):
                        warn.append(f"{f.relative_to(ROOT)}: @rookery/{name}:{v} is not the newest in-tree {name} ({newest(pkgs, name)}); outside [tool.rookery.requires], so a bump will not repin it")
                    continue
                if not satisfies(v, req[name]):
                    fail.append(f"{f.relative_to(ROOT)}: @rookery/{name}:{v} is outside the declared range {req[name]!r}")
        for dep, rng in req.items():
            if dep not in pkgs:
                fail.append(f"{pkg}/{ver}: requires {dep}, which is not in this repo")
                continue
            if not any(satisfies(v, rng) for v in pkgs[dep]):
                fail.append(f"{pkg}/{ver}: no {dep} in the tree satisfies {rng!r}")
            for v in imps.get(dep, ()):
                if v not in pkgs[dep]:
                    fail.append(f"{pkg}/{ver}: pins {dep}:{v}, which is not in this repo")
        # Closure: one version of each package reachable from this one.
        seen = {}

        def walk(p, v):
            for dep, vs in src_imports(p, v).items():
                for dv in vs:
                    if dv in pkgs.get(dep, []) and dv not in seen.setdefault(dep, set()):
                        seen[dep].add(dv)
                        walk(dep, dv)
        walk(pkg, ver)
        for dep, vs in seen.items():
            if len(vs) > 1:
                fail.append(f"{pkg}/{ver}: its closure holds {dep} at {', '.join(sorted(vs, key=vkey))}; want exactly one")
    fail.extend(consumer_failures(pkgs))
    fail.extend(pnpm_pin_failures(pkgs))
    for line in dict.fromkeys(warn):
        print(f"warning: {line}")
    for line in fail:
        print(line)
    if fail:
        print("check-versions (policy): FAILED")
        return 1
    print(f"check-versions (policy) OK across {len(pkgs)} packages")
    return 0


def bump(pkg, minor=False, dry_run=False):
    """Move `pkg` to its next version in place: its manifest, every exact
    `@rookery/pkg:old` pin in the tree, and with `minor` the range each
    dependent declares for it. A patch bump leaves ranges alone because the
    default upper bound admits it; a dependent whose range does not is an error."""
    pkgs = packages()
    if pkg not in pkgs:
        print(f"bump: no package {pkg!r} under packages/")
        return 1
    old = newest(pkgs, pkg)
    x, y, z = vkey(old)
    new = f"{x}.{y + 1}.0" if minor else f"{x}.{y}.{z + 1}"
    new_range = f">={new}, <0.{y + 2}.0" if minor and x == 0 else f">={new}, <{x + 1}.0.0"
    writes = {}

    def edit(path, fn):
        text = writes.get(path)
        if text is None:
            text = path.read_text()
        out = fn(text)
        if out != text:
            writes[path] = out

    manifest_path = PKGS / pkg / "typst.toml"
    edit(manifest_path, lambda t: re.sub(
        r'^(version\s*=\s*)"' + re.escape(old) + '"', lambda m: f'{m.group(1)}"{new}"', t, count=1, flags=re.M))
    if manifest_path not in writes:
        print(f"bump: could not find version = \"{old}\" in {manifest_path.relative_to(ROOT)}")
        return 1

    spec = re.compile(r"@rookery/" + re.escape(pkg) + ":" + re.escape(old) + r"(?!\d|\.\d)")
    for d in ("packages", "site", "examples", "example", "docs"):
        if (ROOT / d).is_dir():
            for f in text_files(ROOT / d):
                edit(f, lambda t: spec.sub(f"@rookery/{pkg}:{new}", t))

    fail = []
    for other in pkgs:
        rng = requires(other, newest(pkgs, other)).get(pkg)
        if other == pkg or rng is None:
            continue
        if minor:
            def set_range(t):
                lines, in_req = t.split("\n"), False
                for i, line in enumerate(lines):
                    if line.startswith("["):
                        in_req = line.strip() == "[tool.rookery.requires]"
                    elif in_req and re.match(rf"{re.escape(pkg)}\s*=", line):
                        lines[i] = f'{pkg} = "{new_range}"'
                return "\n".join(lines)
            edit(PKGS / other / "typst.toml", set_range)
        elif not satisfies(new, rng):
            fail.append(f"{other}: range {rng!r} for {pkg} does not admit {new}; bump {pkg} with --minor")
    if fail:
        print("\n".join(fail))
        return 1

    print(f"{pkg}: {old} -> {new}")
    for f in sorted(writes):
        print(f"  {f.relative_to(ROOT)}")
        if not dry_run:
            f.write_text(writes[f])
    if not dry_run:
        subprocess.run([str(ROOT / "scripts" / "namespace-view.sh")], check=True, stdout=subprocess.DEVNULL)
    return 0


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "check":
        sys.exit(check())
    if cmd == "bump":
        args = sys.argv[2:]
        names = [a for a in args if not a.startswith("--")]
        flags = {a for a in args if a.startswith("--")}
        if len(names) != 1 or flags - {"--minor", "--dry-run"}:
            sys.exit("usage: versions.py bump PKG [--minor] [--dry-run]")
        sys.exit(bump(names[0], "--minor" in flags, "--dry-run" in flags))
    sys.exit(__doc__)
