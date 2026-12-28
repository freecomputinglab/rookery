# Grove: why the query language looks like Typst

> **Status: decided in outline (2026-12-28).** Grove's syntax is a subset of
> Typst's expression syntax, it has three semantic rules of its own, and its
> wire, disk and declaration form is a JSON syntax tree with a JSON Schema.
> The exact subset, the JSON tree and the implementation language are still
> open; they are tracked as birds under the `feat-groves` label. This document
> records why grove took this shape rather than SQL, CEL, Datalog or the
> DEVONthink-style syntax rookery already had.

## What grove is for

A grove is a set of ideas. Every tag key defines one, and a defined grove is a
named query over tags and other groves, so the query language is what produces
groves. Grove is that language. Queries appear in three places:

- **Grove definitions**: `accessible` is `public and open`.
- **Boundary policies**: each policy entry carries a query over the far end of
  an edge, e.g. "ideas in `team` may link into `private`". Here a query decides
  what a reader can see, so it carries security weight.
- **Search**: the reader-facing bar narrows ideas by tags before scoring them.

Membership is a unary predicate over one idea's tags. An idea's tags are a
dictionary from key to value: `none` for a plain tag, or a Typst value such as
a dictionary holding a `datetime`. Grove has to express:

- boolean combinations of plain tags, tersely: `a`, `a and b`,
  `(a or b) and not c`, `not a or (b and c)`;
- tests on the values inside tags: "ideas tagged `a` whose `a.date` is after
  8 November 2025";
- literals of Typst's types, above all dates.

Three properties are not negotiable. `not G` must be exactly the complement of
`G`, because groves are security boundaries and a policy written against
`not private` must cover everything `private` does not. A query must be
serializable, so policies can be sent over the wire and stored on disk. And
the same query must mean the same thing in Typst (core's membership gate, run
inside `#idea` without `#context`), in the browser (search) and in Lean (where
rookery's packages are modelled as types).

## The candidates

### The DEVONthink-style syntax (what search had)

`@rookery/search`'s tag-query language was modelled on DEVONthink's: `&`, `|`
and `!`, an implicit `&` between words, a `-` that negates a fresh atom,
prefix matching and folding of `-`, `_` and space. It is very terse —
`(!a)&b` — and it is lenient: a malformed query such as `!(public|open` is
silently repaired. That is right for a search bar, where a reader types fast
and a partial query should still return something.

It is wrong for groves. Lenient repair means a typo in a policy silently
changes who can see what. Prefix matching means `pub` matches `public`. It has
no values, so it cannot express the date test at all. And its escape set
`( ) | & ! \` is frozen, so adding operators later would be a breaking change.

It survives as search's bar syntax, compiled into grove's JSON form rather
than kept as a second grammar.

### SQL's `WHERE` clause

A grove query decides membership and nothing else: what to show, and in what
order, belongs to whatever uses the result. That is precisely SQL's `WHERE`
clause, run once per idea, and for a while it was the leading proposal. SQL
is the query syntax non-programmers are most likely to know. Its precedence
(`NOT` over `AND` over `OR`) matches what search already did. It has typed
literals (`DATE '2025-11-08'`), sets (`IN`) and ranges (`BETWEEN`). Obsidian's
Dataview, the closest prior art among note-taking tools, is SQL-shaped over
notes and tags.

It loses on four counts:

- **`NULL`.** SQL's three-valued logic makes `a.date > X` unknown on an idea
  without `a`, and `NOT (a.date > X)` unknown too, so the idea matches neither
  query. That breaks the complement property groves rely on. Grove would have
  had to override SQL here, so SQL compliance was partial at the one point
  that matters most.
- **Existence.** "This idea has the tag `a`" has no direct SQL form. Grove
  would have had to invent a rule that a bare name is an existence test.
- **Identifiers.** `in-progress` is not a valid unquoted SQL identifier.
- **Literals are foreign to rookery's authors.** `DATE '…'`, `TIMESTAMP '…'`,
  `INTERVAL`, and `CAST` are a second type vocabulary beside Typst's, and
  Typst's datetimes do not map onto them cleanly (see below).

### CEL (Common Expression Language)

CEL is Google's expression language for conditions attached to grants. It is
used in Kubernetes (CRD validation, admission policies), Google Cloud IAM
Conditions and Cloud Armor, Envoy's RBAC filter, SpiceDB caveats, Cerbos and
Buf's `protovalidate`. A grove policy entry, a condition attached to a grant,
has exactly the shape CEL was built for. CEL is typed against a declared
environment, hermetic, guaranteed to terminate, and has a specification with a
conformance suite.

It loses on fit with rookery's authors and with grove's semantics:

- **Syntax.** It is C-like (`&&`, `||`, `!`, `==`). Bare names are declared
  variables, so tag existence needs `has(tags.a)`, and the commonest grove
  query becomes `(has(tags.a) || has(tags.b)) && !has(tags.c)`.
- **Missing data.** A missing field is an error, and `!error` is still an
  error, so `!(tags.a.date > X)` fails on an idea without `a`. CEL makes the
  missing-value problem loud rather than solving it; complement still needs a
  rule of grove's own.
- **No date-only type.** Timestamps are RFC 3339 with a zone; Typst datetimes
  have no zone and come in date-only and full kinds.
- **Its audience is engineers writing configuration.** Nothing in note-taking
  or writing uses it.
- **Implementation.** Full CEL (macros, its type system, protobuf semantics) is
  a large thing to reimplement in Typst, so "CEL-compliant" would really mean
  "a CEL subset", which is no more standard than a subset of anything else.

What grove takes from CEL: type checking against a declared environment (a
query is checked against the declared tag types before it runs), list
quantifiers as a later addition (`a.authors.any(x => x == "lox")`), and a
specification with shared conformance cases as the way several
implementations are kept in step.

### Datalog

Datalog (and its policy descendants, such as OPA's Rego) defines relations by
rules, with joins and recursion: `accessible(X) :- public(X), open(X).` Grove's
defined groves are, semantically, a fragment of Datalog: unary predicates,
no recursion (definitions must be acyclic), and negation only over
already-defined groves, which is Datalog's stratified negation under another
name.

Datalog's power is exactly what grove does not need. Membership is a unary
test on one idea's own tags; there is nothing to join and recursion is
deliberately excluded. Its rule syntax is unfamiliar to Typst authors, and its
negation needs stratification rules that grove gets for free from acyclic
definitions.

Where Datalog does fit is the reference graph. Whether content of `private`
can reach a page outside it along a chain of transclusions is transitive
closure, Datalog's canonical example. That is analysis over a build's graph,
done by Lean or a static checker, not a query an author writes. If rookery
ever wants an executable checker for those properties beside the Lean proofs,
Datalog is the natural language for it.

### A subset of Typst

Rookery's authors write Typst. Typst's expression syntax already contains a
readable boolean query language:

```typc
a
a and b
(a or b) and not c
not a or (b and c)
a.date > datetime(year: 2025, month: 11, day: 8)
todo.state in ("open", "blocked")
meeting.with == <idea:osei>
project.name.starts-with("rookery")
```

Every one of these is valid Typst code. Checked against Typst 0.15.1:

- `and`, `or` and `not` are words, as readable as SQL's. `and` binds tighter
  than `or`, and `not 1 == 2` parses as `not (1 == 2)`.
- Kebab-case tags such as `in-progress` are valid identifiers.
- Comparisons, `in` and `not in` exist. Methods such as `starts-with` and
  `contains` replace `LIKE`; `year()` replaces `EXTRACT`.
- Literals are Typst's own constructors (`datetime(..)`, `duration(days: 3)`,
  `"text"`, `<idea:x>`), and these are exactly what `repr` prints. When Typst
  serializes a non-JSON value to JSON it writes its `repr`, so Typst itself
  produces grove's canonical literal text.
- `eval("datetime(year: 2025, month: 11, day: 8)", mode: "code", scope: (:))`
  returns a real `datetime`, and `eval("<idea:osei>", mode: "code")` a real
  label, so core's evaluator can build exact Typst values from literals.
- Comparing a date-only datetime with a full one is a Typst error
  (`cannot compare date and datetime`), and grove adopts it rather than
  inventing an ordering. Typst datetimes have no zone, and grove rejects a
  zoned literal (Typst's `toml` decoder silently drops a `Z`).
- In Typst source a query is a raw block, so it needs no escaping:
  `` grove(`team and not contractor`) ``, or a ```` ```typc ```` block for
  editor highlighting. Computed values are parameters substituted with `repr`:
  `` grove(`a.date > cutoff`, cutoff: datetime.today() - duration(days: 30)) ``.

Typst's syntax, though, is not Typst's evaluation. Three rules depart from it,
and they are the same three SQL would have needed:

1. **A bare name tests that the tag exists.** In Typst, `a` would be an
   unbound variable. In grove it is the grove `a`. A name cannot be both a
   boolean and the dictionary `a.date` reaches into, so grove needs its own
   evaluator rather than `eval` with a scope.
2. **A missing value fails a positive test.** `==`, `in` and the orderings
   are false on an idea without the value, not an error. `!=` and `not in`
   are shorthand for `not (==)` and `not (in)`, so `todo.state != "done"`
   matches an idea with no `todo` at all. Excluding it is written out:
   `todo and todo.state != "done"` requires the tag, and
   `"state" in todo and ..` requires the key.
3. **`not` is set complement.** `not a.date > d` includes ideas without `a`,
   and `not G` is exactly the complement of `G`.

This is two-valued logic. It can be explained to a Typst author in one line:
names are tags, a missing value never passes a positive test, and `!=` means
`not ==`. De Morgan holds for `!=` and `not in`, but not for the orderings:
`deadline < d` and `not (deadline >= d)` differ on every idea without a
deadline.

What grove gives up: the terse `&`, `|`, `!` (kept in search's bar); tags that
are not Typst identifiers (they need an escape such as `tag("…")`, or rookery
requires identifier keys); and key wildcards like `proj-*`, which are not
Typst (a function like `prefix("proj-")`, or none in grove).

## The JSON form

Grove has a second, machine form: its syntax tree as JSON, round-tripping
exactly with the text and validated by a JSON Schema in core. The text is how
people write grove; the JSON is how it travels and is stored.

```json
{"and": [{"or": [{"tag": "a"}, {"tag": "b"}]}, {"not": {"tag": "c"}}]}
```

```json
{"cmp": ">", "path": ["a", "date"],
 "value": {"datetime": {"year": 2025, "month": 11, "day": 8}}}
```

A literal carries its Typst constructor's named fields, so text, JSON and
`repr` line up. MongoDB's query documents are the closest existing format, and
their semantics are surprisingly close (`$exists`, and a `$not` that matches
documents lacking the field, which is grove's rule 3). They do not round-trip
with the text: keys imply an `AND`, and paths are dotted strings. JSON Logic is
widely implemented but has the same problem. So grove uses its own tree.

The JSON form makes the grove declaration (groves, policies, handler names) a
JSON file, `groves.json`, which rheo can inject into a build directly, and
gives search's lenient bar a target: it compiles reader input into the same
tree that groves evaluate.

## Implementation: open

Grove has to run in Typst, in the browser, and in some relation to Lean. The
leading architecture is a single WebAssembly evaluator taking grove JSON and
an idea's tags: Typst loads it as a plugin (pure, memoized, callable from
`#idea`), and the browser loads the same module for search. That would remove
the Typst/JS twin implementations search maintains today.

The language for that evaluator is undecided:

- **Lean, compiled to wasm**, so the proofs are about the code that runs and
  grove shares a language with the package types. Lean's runtime has to fit
  Typst's import-free plugin sandbox, which a spike is testing.
- **Rust, verified with Aeneas** (Rust translated into Lean and proved against
  a Lean denotation), keeping Lean as the proof language.
- **Rust, verified with Verus**, more established for systems code, with the
  specification in Verus rather than Lean.
- **Typst and JS twins pinned by generated fixtures**, the current shape: no
  binary, core stays pure Typst, weakest guarantee.

The firm reason for Lean in rookery is modelling packages as types, so their
interactions can be reasoned about. Rookery as Typst plus Lean is appealing
but not required, and grove's implementation language need not follow it.
