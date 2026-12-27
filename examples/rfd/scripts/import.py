#!/usr/bin/env python3
"""Fetches Oxide's public RFDs and converts them to Typst under content/_lib/rfds/.

Each RFD's AsciiDoc goes through `asciidoctor -b docbook5` and
`pandoc -f docbook -t typst`. The output is Oxide's text, so it lands in
gitignored paths and is never committed. Set ROOKERY_IMPORT_TMP to keep the
temporary files in a directory of your choosing.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request

API = "https://rfd-api.shared.oxide.computer"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "content", "_lib", "rfds")
SHARED_PREFIX = "https://rfd.shared.oxide.computer/rfd/"

# Raw spans (fenced blocks, then inline code) are literal text; labels and
# references inside them are not rewritten.
RAW = re.compile(r"(```.*?```|`[^`\n]*`)", re.S)
# Arguments are skipped string-aware: an alt text may contain parentheses.
IMAGE = re.compile(r'#?image\(\s*"([^"]*)"(?:[^)"]|"(?:[^"\\]|\\.)*")*\)')
RFD_LINK = re.compile(r'#link\("' + re.escape(SHARED_PREFIX) + r'0*(\d+)[^"]*"\)(\[)?')


def get_json(path):
    with urllib.request.urlopen(API + path, timeout=60) as r:
        return json.load(r)


def outside_raw(text, fn):
    parts = RAW.split(text)
    return "".join(p if i % 2 else fn(p) for i, p in enumerate(parts))


def prepare_docbook(xml):
    # pandoc drops <anchor/> and the bibliography elements, so a citation
    # like <<rfd5>> would point at nothing. Anchors become empty id-bearing
    # phrases, cross-references link to their own id, and each bibliography
    # becomes a plain list.
    # asciidoctor writes an author's address as `&lt;a@b&gt` with the final
    # semicolon missing, which is not well-formed XML.
    xml = re.sub(r"&gt(?![;\w])", "&gt;", xml)
    # Its `<authorinitials>` carries a bare `&` for the same reason, and
    # pandoc does not use it.
    xml = re.sub(r"<authorinitials>.*?</authorinitials>", "", xml, flags=re.S)
    xml = re.sub(
        r'<anchor xml:id="([^"]*)"[^>]*/>', r'<phrase xml:id="\1"></phrase>', xml
    )
    xml = re.sub(
        r'<xref linkend="([^"]*)"[^>]*/>', r'<link linkend="\1">[\1]</link>', xml
    )
    for pat, rep in (
        (r"<bibliography[^>]*>", "<section>"),
        (r"</bibliography>", "</section>"),
        (r"<bibliodiv>", "<itemizedlist>"),
        (r"</bibliodiv>", "</itemizedlist>"),
        (r"<bibliomixed>", "<listitem><para>"),
        (r"</bibliomixed>", "</para></listitem>"),
        (r"</?bibliomisc>", ""),
    ):
        xml = re.sub(pat, rep, xml)
    return xml


LINK_REF = re.compile(r'#link\((?:<([^>]+)>|label\("([^"]*)"\))\)\[')
LABEL_DEF = re.compile(r"(?<![\\\w(])<([\w][\w:.\-]*)>")
AT_REF = re.compile(r"(?<![\\\w@])@([\w][\w:.\-]*)")


def prefix_anchors(text, number):
    # Labels are global to the compile and every RFD body is placed on one
    # host page, so each label, and each reference to one, carries the RFD's
    # number. Headings are unnumbered, so a reference becomes an explicit
    # link rather than `@name`. A reference to a label the body never
    # defines stays as plain text.
    pre = f"r{number:04d}-"
    defined = set()
    outside_raw(text, lambda p: defined.update(LABEL_DEF.findall(p)) or p)

    def link(m):
        name = m.group(1) or m.group(2)
        return f"#link(<{pre}{name}>)[" if name in defined else "#["

    def ref(m):
        name = m.group(1)
        return f"#link(<{pre}{name}>)[#\"{name}\"]" if name in defined else name

    def go(p):
        p = LINK_REF.sub(link, p)
        p = AT_REF.sub(ref, p)
        return LABEL_DEF.sub(lambda m: f"<{pre}{m.group(1)}>", p)

    return outside_raw(text, go)


ALIGNED_TABLE = re.compile(r"^([ \t]*)(#?)align\(center\)\[#table\(\n", re.M)


def unwrap_tables(text):
    # Pandoc centres a table with `align(center)[#table(...)]`; HTML export
    # ignores the alignment and warns once per table. The wrapper opens and
    # closes on lines of the same indent, with the table's own lines deeper;
    # a table may nest another in a cell.
    out, pos = [], 0
    for m in ALIGNED_TABLE.finditer(text):
        if m.start() < pos:
            continue
        close = re.compile(r"^" + re.escape(m.group(1)) + r"\)\]", re.M).search(text, m.end())
        if not close:
            continue
        out.append(text[pos : m.start()])
        out.append(f"{m.group(1)}{m.group(2)}table(\n")
        out.append(unwrap_tables(text[m.end() : close.start()]))
        out.append(f"{m.group(1)})")
        pos = close.end()
    out.append(text[pos:])
    return "".join(out)


def omit_images(text):
    return IMAGE.sub(lambda m: f"[_(image omitted: {m.group(1)})_]", text)


def link_rfds(text, imported):
    # Rewrites the link head only; a trailing `[text]` is kept as written.
    # A link that carried no text gets `[RFD n]`.
    out, pos = [], 0
    for m in RFD_LINK.finditer(text):
        n = int(m.group(1))
        if n not in imported:
            continue
        out.append(text[pos : m.start()])
        out.append(f'#hyperlink("{n:04d}")')
        out.append("[" if m.group(2) else f"[RFD {n}]")
        pos = m.end()
    out.append(text[pos:])
    return "".join(out)


def typst_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def typst_array(items):
    if not items:
        return "()"
    return "(" + ", ".join(typst_str(i) for i in items) + ",)"


def author_names(authors):
    names = []
    for a in (authors or "").split(";"):
        a = re.sub(r"<[^>]*>", "", a).strip()
        if a:
            names.append(a)
    return names


def label_list(labels):
    out = []
    for l in (labels or "").split(","):
        l = l.strip().lower().replace(" ", "-")
        if l:
            out.append(l)
    return out


def first_line(msg):
    # A header line ending in a colon ("Invalid XML:") carries no cause; the
    # detail is on the next non-empty line.
    lines = [l.strip() for l in (msg or "").splitlines() if l.strip()]
    if not lines:
        return "unknown error"
    if lines[0].endswith(":") and len(lines) > 1:
        return f"{lines[0]} {lines[1]}"
    return lines[0]


def convert(number, tmp):
    raw = get_json(f"/rfd/{number:04d}/raw")
    adoc, xml, typ = (os.path.join(tmp, f"{number:04d}.{e}") for e in ("adoc", "xml", "typ"))
    with open(adoc, "w") as f:
        f.write(raw["content"])
    r = subprocess.run(["asciidoctor", "-b", "docbook5", "-o", xml, adoc], capture_output=True, text=True)
    if r.returncode:
        raise RuntimeError(first_line(r.stderr))
    with open(xml) as f:
        prepared = f.read()
    with open(xml, "w") as f:
        f.write(prepare_docbook(prepared))
    r = subprocess.run(["pandoc", "-f", "docbook", "-t", "typst", xml], capture_output=True, text=True)
    if r.returncode:
        raise RuntimeError(first_line(r.stderr))
    body = omit_images(unwrap_tables(prefix_anchors(r.stdout, number)))
    with open(typ, "w") as f:
        f.write(body)
    r = subprocess.run(
        ["typst", "compile", typ, os.devnull, "--format", "pdf"], capture_output=True, text=True
    )
    if r.returncode:
        raise RuntimeError(first_line(r.stderr))
    return body


REQUIRED_TOOLS = ("asciidoctor", "pandoc", "typst")


def main():
    for tool in REQUIRED_TOOLS:
        if shutil.which(tool) is None:
            print(f"import.py: missing {tool}; run inside the repo devShell", file=sys.stderr)
            return 1
    index = get_json("/rfd")
    total = len(index)
    base = os.environ.get("ROOKERY_IMPORT_TMP")
    if base:
        os.makedirs(base, exist_ok=True)
    bodies = {}
    with tempfile.TemporaryDirectory(dir=base) as tmp:
        for entry in index:
            n = entry["rfd_number"]
            try:
                bodies[n] = convert(n, tmp)
            except Exception as e:
                print(f"skip {n:04d}: {first_line(str(e))}")

    if not bodies:
        print("import.py: no RFD converted; leaving the output untouched", file=sys.stderr)
        return 1

    oxide = os.path.join(OUT, "oxide")
    os.makedirs(oxide, exist_ok=True)
    for name in os.listdir(oxide):
        os.remove(os.path.join(oxide, name))
    imported = set(bodies)
    meta = {e["rfd_number"]: e for e in index}
    for n in sorted(bodies):
        e = meta[n]
        with open(os.path.join(oxide, f"{n:04d}.body.typ"), "w") as f:
            f.write(
                '#import "/content/_lib/rookery.typ": hyperlink\n'
                + link_rfds(bodies[n], imported)
            )
        disc = typst_str(e["discussion"]) if e.get("discussion") else "none"
        with open(os.path.join(oxide, f"{n:04d}.typ"), "w") as f:
            f.write(
                '#import "/content/_lib/rfd.typ": rfd\n'
                f"#rfd(number: {n}, title: {typst_str(e['title'])}, state: {typst_str(e['state'])}, "
                f"authors: {typst_array(author_names(e.get('authors')))}, "
                f"labels: {typst_array(label_list(e.get('labels')))}, "
                f'discussion: {disc})[#include "{n:04d}.body.typ"]\n'
            )
    with open(os.path.join(OUT, "oxide.typ"), "w") as f:
        for n in sorted(bodies):
            f.write(f'#include "oxide/{n:04d}.typ"\n')
    print(f"imported {len(bodies)} of {total}, skipped {total - len(bodies)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
