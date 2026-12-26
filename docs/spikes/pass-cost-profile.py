#!/usr/bin/env python3
"""Attribute a Typst timing trace to source lines, per convergence pass.

Reads the trace `rheo compile --timings <out.json>` writes: a single-line JSON
array of Chrome trace events (`ph` "B"/"E" only, one thread, `ts` in
microseconds) from several threads interleaved, where `func call` events carry
`args.file` and `args.line`, and passes are bracketed by events named
`iter (1)` ... `iter (5)`.

A package file's `line` reads 5 below the source line it names: subtract 5
before looking a printed site up in the source.

The trace of a large site runs to gigabytes, so it is streamed in fixed-size
chunks and matched with a regex rather than parsed with `json.load`.

Each thread keeps its own stack. Self time is a frame's duration minus its
children's, summed across threads; shares are of a pass's summed self time.
A frame whose work runs on other threads keeps its waiting time as self
time, which inflates scheduling events such as `bundle` and `realize` but
not the per-line `func call` rows.
Inclusive time double-counts recursion: a function that calls itself is
charged once per frame on the stack.
"""

import argparse
import json
import re
from collections import defaultdict

EVENT = re.compile(
    rb'\{"name":"((?:[^"\\]|\\.)*)","cat":"[^"]*","ph":"([BE])","ts":([0-9.eE+-]+),'
    rb'"pid":\d+,"tid":(\d+),"args":(null|\{(?:[^{}"]|"(?:[^"\\]|\\.)*")*\})\}'
)
FILE_LINE = re.compile(rb'"file":"((?:[^"\\]|\\.)*)","line":(\d+)')
PASS = re.compile(rb"^iter \((\d+)\)$")


def site_of(name, args):
    if args == b"null":
        return name.decode(), None, None
    m = FILE_LINE.search(args)
    if m is None:
        return name.decode(), None, None
    path = json.loads(b'"' + m.group(1) + b'"')
    return name.decode(), path.replace('"', ""), int(m.group(2))


def scan(path, chunk_size):
    self_t = defaultdict(float)
    incl_t = defaultdict(float)
    calls = defaultdict(int)
    pass_t = defaultdict(float)
    stacks = defaultdict(list)
    thread_t = defaultdict(float)
    current = 0
    events = 0
    tail = b""
    with open(path, "rb") as f:
        while True:
            chunk = f.read(chunk_size)
            if not chunk:
                break
            buf = tail + chunk
            end = 0
            for m in EVENT.finditer(buf):
                end = m.end()
                events += 1
                name, ph, ts, tid, args = m.group(1), m.group(2), float(m.group(3)), m.group(4), m.group(5)
                p = PASS.match(name)
                if p is not None:
                    if ph == b"B":
                        current = int(p.group(1))
                        pass_t[current] -= ts
                    else:
                        pass_t[current] += ts
                        current = 0
                    continue
                stack = stacks[tid]
                if ph == b"B":
                    stack.append([site_of(name, args), ts, 0.0])
                    continue
                key, start, child = stack.pop()
                dur = ts - start
                k = (current,) + key
                self_t[k] += dur - child
                incl_t[k] += dur
                calls[k] += 1
                if stack:
                    stack[-1][2] += dur
                else:
                    thread_t[current] += dur
            tail = buf[end:]
            if len(tail) > 1 << 20:
                raise SystemExit("unmatched trace text over 1 MiB; the event regex no longer fits this trace")
    return self_t, incl_t, calls, pass_t, thread_t, len(stacks), events


def top(rows, n):
    return sorted(rows.items(), key=lambda kv: -kv[1])[:n]


def report(self_t, incl_t, calls, pass_t, thread_t, threads, events, n):
    print(f"events: {events}, threads: {threads}")
    total = sum(pass_t.values())
    for p in sorted(pass_t):
        print(f"pass {p}: {pass_t[p] / 1e6:.2f}s wall ({100 * pass_t[p] / total:.1f}% of passes), {thread_t[p] / 1e6:.2f}s thread time")
    for p in sorted(pass_t):
        span = sum(t for (q, *_), t in self_t.items() if q == p) or 1.0
        by_line, by_name, by_file, incl_line = (defaultdict(float) for _ in range(4))
        for (q, name, file, line), t in self_t.items():
            if q != p:
                continue
            by_name[name] += t
            if file is not None:
                by_line[(file, line)] += t
                by_file[file] += t
        for (q, name, file, line), t in incl_t.items():
            if q == p and file is not None and name == "func call":
                incl_line[(file, line)] += t
        print(f"\n== pass {p} ({pass_t[p] / 1e6:.2f}s wall, {span / 1e6:.2f}s thread time)")
        print("-- self time by event name")
        for k, t in top(by_name, n):
            print(f"{100 * t / span:6.1f}%  {t / 1e6:8.2f}s  {k}")
        print("-- self time by file")
        for k, t in top(by_file, n):
            print(f"{100 * t / span:6.1f}%  {t / 1e6:8.2f}s  {k}")
        print("-- self time by line")
        for (file, line), t in top(by_line, n):
            print(f"{100 * t / span:6.1f}%  {t / 1e6:8.2f}s  {file}:{line}")
        print("-- inclusive time by line (func call; recursion double-counts)")
        for (file, line), t in top(incl_line, n):
            c = sum(v for (q, nm, fl, ln), v in calls.items() if q == p and fl == file and ln == line and nm == "func call")
            print(f"{100 * t / span:6.1f}%  {t / 1e6:8.2f}s  {c:>9} calls  {file}:{line}")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("trace", nargs="?", help="trace JSON written by `rheo compile --timings`")
    ap.add_argument("--top", type=int, default=25, help="rows per table (default 25)")
    ap.add_argument("--chunk-mib", type=int, default=64, help="read size in MiB (default 64)")
    a = ap.parse_args()
    if a.trace is None:
        ap.error("a trace path is required")
    report(*scan(a.trace, a.chunk_mib << 20), a.top)


if __name__ == "__main__":
    main()
