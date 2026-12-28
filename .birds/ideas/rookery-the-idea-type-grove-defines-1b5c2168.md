---
id: rookery-the-idea-type-grove-defines-1b5c2168
short-id: 1b
title: The idea type grove defines
created-at: 2026-12-28T12:38:06+01:00
priority: 4
labels:
- feat-groves
- human
deps: []
closed: false
---
Grove is a query language over a specification of an **idea**, and that specification belongs to grove, not to any one store of ideas. Rookery implements it, with ideas written in Typst; birds implements it, with ideas in Markdown, Typst, Org or rookery's `#todo(..)` by default. The shape is settled in outline with the operator (2026-12-28): the idea type is defined in grove as a Lean (or other custom) type, and a query reaches **`id`, `title`, `created`, `body` and `tags`** as its first layer, with the richer shape of tags (typed values, nested dictionaries; the typed-tags bird, `1db`) beneath `tags`. Nothing in the type assumes the body is Typst. Today the two implementations disagree: rookery's row (`packages/core/schema.json`) has `name`, `title`, `tags`, `created`, `from`, `descends`, `href`, `body`, `data` and `kinds`, and describes `body` as "Typst markup source"; birds' `NodeFields` (`crates/ideas/src/tree.rs` in the birds repo) has `id`, `short_id`, `title`, `description`, `priority`, `labels`, `deps`, `closed`, `closed_at`, `created_at`, `repo` and `branch`, and no tags at all. Birds renames `labels` to `tags` as part of this (its own bird in the birds repo, `birds-rs-labels-become-tags-d4b19942`), since labels are tags whose values are all null. This is a design session, not code.

## Solution

A recorded definition of the idea type, written as the Lean type (or a draft of it) plus its JSON Schema, with each implementation's mapping onto it, and the grove query language bird (`394`) edited so its paths start at the idea.

## Method

**Settled (2026-12-28):**

- Grove defines the idea type; rookery and birds are implementations of it. Core's `schema.json` row and birds' `NodeFields` are each a projection onto it (or a superset of it), never its definition.
- The first layer is `id`, `title`, `created`, `body` and `tags`, all reachable from a query. Tags carry the more complex structure beneath.
- Birds' `labels` become `tags`.

**Open decisions:**

1. **Path syntax.** Either every path starts at the idea (`tags.todo.state`, `tags.private and not tags.team`, `created > datetime(..)`), or the five field names are reserved and any other bare name means a tag (`todo.state` is `tags.todo.state`, `private` tests the tag `private`). The second keeps today's grove text and "every tag key is a grove", at the cost of five names no tag key may use. Decide, and whether `title` alone (a bare field name) tests presence, as a bare tag name does.
2. **Field types.** `id`: string, or label (`<idea:osei>`, which grove literals already have)? `created`: `datetime`, date-only or full (Typst refuses to compare the two kinds; rookery allows both). `title`: optional, so `title == "x"` follows the missing-value rules of `30`. Whether an idea with no title gets its derived label here or `none`.
3. **What `body` is.** The type holds the body as text with its format beside it (`typst`, `markdown`, `org`), or as a plain-text projection that is the same whatever the source format (what rookery's `ideas()` already hands out, `packages/core/src/data.typ:218`). A query over source text means `body.contains("#window")` matches Typst ideas only; a projection is format-blind. Decide which, and which operations grove offers on it (`contains`, `starts-with`): string operations are what open decision 1 of `394` flags as costing decidability of containment.
4. **`body` in the build gate.** `#idea` decides membership without `#context`, from its plain arguments, while the body there is Typst content; the plain-text projection is derived with a reference resolver (`_body-plain-with` in `packages/core/src/pure.typ`). Decide whether membership may depend on `body` at all, or whether `body` is queryable in search and listings but not in defined groves, policies and roles.
5. **`body` in roles.** Birds' roles bird (`fa6` in the birds repo) computes an edit's effect from tags alone and treats body edits as a separate question. If a grove may test `body` or `title`, editing either can change membership, so its edit rule has to range over the whole idea. Decide together with 4.
6. **Everything else.** Where each remaining field goes: rookery's `from`, `descends`, `href`, `data`, `kinds`; birds' `short_id`, `priority`, `deps`, `closed`, `closed_at`, `repo`, `branch`. Each becomes a tag (`priority: 3`), stays implementation-only and unqueryable, or joins the first layer. `deps` is relational and meets the parameters bird's relational-context question (`984`, open decision 4).
7. **Ids across implementations.** Rookery's `name` is a note name with its prefix stripped; birds' `id` is a path-safe string with a project prefix. Decide whether the type's `id` is one of these, and whether an idea's id is unique per rookery, per birds project, or globally (federation, `f63`).

**Co-design.** `1db` decides the types beneath `tags` and the Lean model this type sits in; `394` decides the syntax that reaches the fields; `30` decides missing values (an untitled idea). Best settled before `394`.

**Not in scope:** the birds rename itself (its own bird), tag value types (`1db`).

**Done when:** the type and its schema are recorded here, `394`'s paths and denotation match it, core's `schema.json` `body` description no longer says Typst, and the implementation birds that read or write idea rows are edited to match.