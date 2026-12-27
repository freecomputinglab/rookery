#!/usr/bin/env python3
"""Version policy for the @rookery packages (CLAUDE.md, "Versioning").

  versions.py check                          policy checks behind `just check-versions`
                                             (packages/ trees, and site/ and each project under examples/
                                             loading one core each)
  versions.py bump PKG OLD NEW [--dry-run]   cut PKG/NEW and cascade to dependents

A package's manifest declares, per rookery package its src/ imports:

    [tool.rookery.requires]
    core = ">=0.2.0, <0.3.0"

Typst imports are exact, so the source pins one version; the range says which
versions that pin may move to without a review.
"""
import json
import re
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PKGS = ROOT / "packages"
SPEC = re.compile(r"@rookery/([a-z-]+):(\d+\.\d+\.\d+)")
SKIP_DIRS = {"dist", "node_modules", ".direnv", "build"}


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
    """name -> sorted list of versions present in the tree."""
    out = {}
    for m in sorted(PKGS.glob("*/*/typst.toml")):
        out.setdefault(m.parent.parent.name, []).append(m.parent.name)
    for vs in out.values():
        vs.sort(key=vkey)
    return out


def manifest(pkg, ver):
    return tomllib.loads((PKGS / pkg / ver / "typst.toml").read_text())


def requires(pkg, ver):
    return manifest(pkg, ver).get("tool", {}).get("rookery", {}).get("requires", {})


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
    d = PKGS / pkg / ver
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
    """Newest dirs whose `packageManager` pnpm pin differs from the shell's pnpm.

    The devShells stop pnpm from switching to the pinned version, so the pin and
    the shell's pnpm are two numbers that must be kept equal by hand.
    """
    pins = []
    for pkg in pkgs:
        f = PKGS / pkg / newest(pkgs, pkg) / "package.json"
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
    """Consumer trees, repo-relative: site, the legacy example/ while it exists,
    and each project directly under examples/."""
    out = ["site"]
    if (ROOT / "example").is_dir():
        out.append("example")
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
        for f in text_files(PKGS / pkg / ver):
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


def bump_plan(pkgs, pkg, old, new):
    """Steps (pkg, old, new, {dep: new dep version}) in topological order."""
    if old not in pkgs.get(pkg, []):
        sys.exit(f"bump: no manifest at {pkg}/{old}/typst.toml")
    if new in pkgs[pkg]:
        sys.exit(f"bump: {pkg}/{new} already exists, refusing to overwrite")
    newest_req = {p: requires(p, newest(pkgs, p)) for p in pkgs}
    deps = {p: set(newest_req[p]) for p in pkgs}
    order, done = [], set()

    def visit(p):
        if p in done:
            return
        done.add(p)
        for d in deps[p]:
            if d in pkgs:
                visit(d)
        order.append(p)
    for p in pkgs:
        visit(p)

    steps = [(pkg, old, new, {})]
    bumped = {pkg: new}
    notes = []
    for p in order:
        if p == pkg:
            continue
        cur = newest(pkgs, p)
        hit = {d: bumped[d] for d in newest_req[p] if d in bumped}
        if not hit:
            continue
        admitted = {d: v for d, v in hit.items() if satisfies(v, newest_req[p][d])}
        for d, v in hit.items():
            if d not in admitted:
                notes.append(f"{p}/{cur}: range {newest_req[p][d]!r} excludes {d} {v}; left alone"
                             + (" for that edge" if admitted else ""))
        if not admitted:
            continue
        a, b, c = vkey(cur)
        nv = f"{a}.{b}.{c + 1}"
        if nv in pkgs[p]:
            sys.exit(f"bump: {p}/{nv} already exists")
        steps.append((p, cur, nv, admitted))
        bumped[p] = nv
    return steps, notes


def sub_tree(d, subs):
    for f in text_files(d):
        s = f.read_text()
        t = s
        for pat, rep in subs:
            t = re.sub(pat, rep, t)
        if t != s:
            f.write_text(t)


def cut(pkg, old, new, repins, pkgs):
    src, dst = PKGS / pkg / old, PKGS / pkg / new
    shutil.copytree(src, dst, ignore=shutil.ignore_patterns(*SKIP_DIRS))
    subs = [
        (rf"@rookery/{pkg}:{re.escape(old)}\b", f"@rookery/{pkg}:{new}"),
        (rf"\b{pkg}/{re.escape(old)}\b", f"{pkg}/{new}"),
    ]
    for dep, dv in repins.items():
        subs.append((rf"@rookery/{dep}:\d+\.\d+\.\d+", f"@rookery/{dep}:{dv}"))
        # path-form references to the dependency's directory
        for ov in pkgs[dep]:
            subs.append((rf"\b{dep}/{re.escape(ov)}\b", f"{dep}/{dv}"))
    sub_tree(dst, subs)
    mf = dst / "typst.toml"
    mf.write_text(re.sub(r'^version = "[^"]*"', f'version = "{new}"', mf.read_text(), count=1, flags=re.M))


def doc_files(d):
    """Text files outside src/ and .marrow.typ: readmes, examples, demos."""
    for f in text_files(d):
        rel = f.relative_to(d)
        if rel.parts[0] != "src" and str(rel) != ".marrow.typ":
            yield f


def doc_repins(d, final, write):
    """Moves every `@rookery/x:v` in d's doc files to final[x]. Returns the
    files that changed (or would)."""
    def swap(m):
        return f"@rookery/{m.group(1)}:{final.get(m.group(1), m.group(2))}"
    hit = []
    for f in doc_files(d):
        s = f.read_text()
        t = SPEC.sub(swap, s)
        if t != s:
            hit.append(f)
            if write:
                f.write_text(t)
    return hit


def uncut_notices(pkgs, final, cut_pkgs):
    """One line per doc file in a newest dir the cascade leaves uncut that pins
    a `@rookery/x:v` older than final[x]. Nothing is edited."""
    out = []
    for p in pkgs:
        if p in cut_pkgs:
            continue
        d = PKGS / p / newest(pkgs, p)
        for f in doc_files(d):
            seen = {}
            for name, v in SPEC.findall(f.read_text()):
                if name in final and vkey(v) < vkey(final[name]):
                    seen[(name, v)] = None
            for name, v in seen:
                out.append(f"{f.relative_to(ROOT)} pins @rookery/{name}:{v}; newest is {final[name]}")
    return out


def consumer_notices(pkgs, steps):
    """One line per consumer file pinning a version the cascade cut. Nothing is edited."""
    cut_from = {(p, o): n for p, o, n, _ in steps}
    out = []
    for tree in consumers():
        for f in sorted(text_files(ROOT / tree)):
            if f.suffix != ".typ":
                continue
            seen = dict.fromkeys(
                (name, v) for name, v in SPEC.findall(f.read_text()) if (name, v) in cut_from)
            for name, v in seen:
                out.append(f"{f.relative_to(ROOT)} still pins @rookery/{name}:{v}; the cascade cut {cut_from[(name, v)]}")
    return out


def bump(args):
    dry = "--dry-run" in args
    args = [a for a in args if a != "--dry-run"]
    if len(args) != 3:
        sys.exit("usage: bump PKG OLD NEW [--dry-run]")
    pkg, old, new = args
    pkgs = packages()
    steps, notes = bump_plan(pkgs, pkg, old, new)
    print("plan (topological order):")
    for p, o, n, rp in steps:
        pins = ", ".join(f"{d}->{v}" for d, v in rp.items()) or "(the bumped package)"
        print(f"  {p}: {o} -> {n}   repin {pins}")
    for n in notes:
        print(f"  notice: {n}")
    # Newest version of each package once the whole cascade exists.
    final = {p: newest(pkgs, p) for p in pkgs}
    final.update({p: n for p, _, n, _ in steps})
    stale = uncut_notices(pkgs, final, {p for p, *_ in steps})
    stale += consumer_notices(pkgs, steps)
    if dry:
        for p, o, n, _ in steps:
            for f in doc_repins(PKGS / p / o, final, False):
                print(f"  docs: {p}/{n}/{f.relative_to(PKGS / p / o)}: repin to newest")
        for n in stale:
            print(f"  notice: {n}")
        return 0
    for p, o, n, rp in steps:
        cut(p, o, n, rp, pkgs)
    for p, _, n, _ in steps:
        for f in doc_repins(PKGS / p / n, final, True):
            print(f"  docs: {f.relative_to(ROOT)}: repinned to newest")
    for n in stale:
        print(f"  notice: {n}")
    print("cut done; run `just check-versions`")
    return 0


if __name__ == "__main__":
    cmd, rest = (sys.argv[1] if len(sys.argv) > 1 else ""), sys.argv[2:]
    if cmd == "check":
        sys.exit(check())
    if cmd == "bump":
        sys.exit(bump(rest))
    sys.exit(__doc__)
