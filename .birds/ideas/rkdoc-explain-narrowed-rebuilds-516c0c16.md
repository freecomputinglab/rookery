---
id: rkdoc-explain-narrowed-rebuilds-516c0c16
short-id: '51'
title: Explain narrowed rebuilds
priority: 3
labels:
- doc-ideas-view
- parked
deps:
- blocked-by:rkdoc-document-ideas-view-ad1ccc50
closed: false
---
Adds a concept section explaining what rheo's narrowed rebuilds do with a rookery, so a reader of this site's docs can understand the feature before it is advertised more widely.

PARKED on purpose: this bird is filed `parked` so fan-out never picks it up. rheo's narrowed rebuilds are measured no faster yet on waterline's real rookery (13-27s, against the 14-24s full rebuild they replace — see `wl-enable-narrowed-rebuilds-for-the-rookery-9025483b` in the waterline repository, and the rheo spike it names). Do not unpark or fly this bird until that measurement has improved and the operator says so.

## Where this work is destined to live

This section describes rheo's `[watch] narrow` (now on rheo's `main`, `crates/core/src/config/mod.rs`; check the released rheo the site pins in `site/rheo.toml` carries it) and core 0.2.0's `#ideas-view`. The docs site is `site/` in rookery itself (`/home/lox/code/_tangled/fcl.ohrg.org/rookery`, on Tangled with only `main`), and it builds against this checkout's own packages (`site/rheo.toml`: `[packages.rookery] path = ".."`). So the site always documents the packages in the same commit, and there is no `dev` branch or GitHub resolution to wait for.

## Precondition (human, before this bird flies)

Depends on the sibling bird "Document ideas-view" (`rkdoc-document-ideas-view-ad1ccc50`) landing first, since this section links to and assumes that reference entry exists. Confirm it is retired, and confirm the performance caveat below still holds (ask the operator, or check `wl-enable-narrowed-rebuilds-for-the-rookery-9025483b`'s status in the waterline repository) before unparking.

## Goal

Add one new `#concept(...)` section to `site/content/concepts.typ`, covering:

1. What `[watch] narrow = true` does: under `rheo watch`, instead of recompiling the whole spine on every edit, rheo recompiles only the vertebra that changed, plus every vertebra that depends on a value it published and which just changed.
2. The mechanism's name and shape, in plain terms: a vertebra ATTACHES a key with a value (what it currently publishes) and BINDS a key (what it depends on); when an attached value changes, every vertebra that bound that key recompiles.
3. The specific keys `@rookery/core` attaches for a rookery, as a table:

   | Key | What it carries |
   |---|---|
   | `idea:<id>` | One note's own record, minus its body. |
   | `idea-body:<id>` | That same note's body alone, as its own key — so a prose-only edit changes this value and nothing else. |
   | `tag:<t>` | One tag, valued with the id of each note carrying it. |
   | `backlinks:<x>` | An outbound link, recorded on the linking note's own page. |
   | `ideas` | The flat aggregate every note also attaches under — the only way to enumerate every note id in the corpus. |

4. Why listing pages use `#ideas-view` rather than plain `#ideas()`: a page that lists ideas has to bind what it lists, or it goes stale under a narrowed rebuild whenever an idea elsewhere is added, retitled, retagged, or reworded. `#ideas()` cannot bind anything itself (see the `#ideas-view` reference entry for why — link to it rather than re-explaining the Typst limitation here). Link: `@idea:ideas-view-reference[`#ideas-view`]` (adjust to whatever label the sibling bird actually attached).
5. The opt-in caveat, stated plainly and without hedging: a page that reads across vertebrae any OTHER way than through ligaments — directly touching another page's state, say, or any mechanism this concept page has not named — goes stale under a narrowed rebuild and nothing will warn you. This is why the setting defaults off.
6. A link to rheo's own docs for the authoritative mechanism description (name the actual contract document rather than paraphrase its guarantees): rheo's `docs/contract.md`, "Ligaments" section (in the rheo repository, not this one — describe it as an external reference rather than linking a path that doesn't resolve on the built site, e.g. "documented in rheo's own `docs/contract.md`, under 'Ligaments'").

Decide placement before writing: `site/content/concepts.typ` groups topic explainers (twelve `#concept` sections as of 2026-12-11 — list them with `rg -n '^#concept\(' site/content/concepts.typ`); `site/content/faq.typ` is phrased as reader questions and answers (confirmed with `rg -n '^#faq\(' site/content/faq.typ`, three hits, each titled as a question). This content is an explainer of a mechanism, not an answer to a single question, so it belongs in `site/content/concepts.typ` as a third `#concept(...)` section — do not put it in `faq.typ`.

## Touches

site/content/concepts.typ

## Steps

1. In `site/content/concepts.typ`, add a new `#concept("narrowed-rebuilds", title: [Narrowed rebuilds])[...]` section after the existing two (anchor `rg -n '^#concept\("referencing-ideas"' site/content/concepts.typ`, one hit — insert after that block's closing `]`).
2. Write the six points from the Goal above, in the site's existing register: short declarative sentences, second person where the existing concepts address the reader directly, present tense. Use a Typst `#table(...)` for the ligament-key list (point 3), matching the column style other tables on this site already use (see the `#ideas` reference's own argument tables in `site/content/reference.typ` for the pattern: `columns: (auto, 1fr)` or similar, a `table.header(...)` row).
3. Link to the `#ideas-view` reference entry and describe the opt-in caveat and rheo's `docs/contract.md` exactly as point 4-6 of the Goal specify.

## Non-goals

- Do not advertise narrowed rebuilds as already fast — state the measurement plainly (13-27s, no faster than a full rebuild yet) if you mention performance at all, or omit a performance claim entirely rather than imply one.
- Do not duplicate the `#ideas-view` reference's own argument table or code examples here — link to it instead.
- Do not touch `site/content/faq.typ` or `site/content/reference.typ`.
- Do not unpark this bird. That is the operator's call once the performance caveat is resolved.

## VERIFY

From the repository root:

```
cd site && rheo compile . --html
rg -n '#concept\("narrowed-rebuilds"' site/content/concepts.typ
rg -n 'idea-body:' site/content/concepts.typ
```

`rheo compile` succeeds. The first `rg` finds the new section. The second finds the ligament-key table's `idea-body:` row.