# @rookery/core

Atomic, interlinked, transcludable notes for Typst.

## Relations between ideas

`#idea` takes two relations to other ideas. Each accepts one name or an array
of them (a label, a string, or a prefixed form like `<idea:x>`).

- `from:` is lineage only: this idea was produced out of the ones it names.
- `descends:` is ordering: this idea comes after the ones it names and waits on them.

The two are independent; an idea that needs both names its target in both.
Both tolerate a target that names no idea (it is kept on the record and draws
nothing), so a note may name work not yet written. Only `descends:` is checked
for cycles, and a cycle panics with `descends cycle` and the ids on it.

A minted page lists Parents and Children (from `from:`), then Ancestors and
Descendants (from `descends:`). Each window is toggled with `display-parents`,
`display-children`, `display-ancestors` and `display-descendants`. Core records
and draws `descends:`; what blocking means is left to packages built on it.

## Syndication

`syndicate: true` emits an Atom-ready beacon per note, with `updated` equal to
`created`. To carry a real `updated`, pass a dictionary holding a function; core
calls it with `(created:, tags-dict:)` and expects a datetime (or `none` to
leave the note out). `@rookery/timeline` derives it from the lifecycle log:

```typ
#import "@rookery/timeline:0.2.1": updated-of
#show: rookery.with(syndicate: (updated: updated-of))
```

`updated` is the only key the dictionary accepts.
