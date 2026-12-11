#import "lib.typ": demo, idea
// `idea as core-idea`: this page's own `idea` (above) is the project's wrapped
// constructor (`_idea.with(exclude-tags: ..)` in `lib.typ`), a different
// function value from the package's own — `#outline(target: ..)` dispatches
// by identity against the LATTER, so the plain import is what the calls below
// need.
#import "@rookery/core:0.2.0": hyperlink, idea as core-idea, ideas-outline, outline, window
#show ref: hyperlink
#show: demo

= Relations: auto-ids, references, prune and promote

// The tagged note sits inside a TITLED but UNTAGGED one, which is what makes
// the pair of `#ideas-outline` calls below demonstrate PRUNE AND PROMOTE: the
// parent shows in the unfiltered index and does not match the filter, so
// under `tagged: "phd"` it is pruned and the child re-based to the top level
// rather than left dangling at a depth with no parent above it.
#idea(title: [Auto note])[
  An auto-id note, referenced below by its label rather than by name.

  #idea("pinned", title: [Pinned], tags: ("phd", "draft"))[
    A pinned note, referenced from prose further down this page.
  ]
]

A plain link to the label `#idea` sets on every note: #link(label("idea:pinned"))[jump to the pinned note].
Same thing via `#hyperlink`: #hyperlink("pinned")[jump to the pinned note].

// Without `#show ref: hyperlink` above, `@idea:pinned` would resolve (the
// `<idea:pinned>` label exists as soon as `#idea("pinned")` runs) but render
// as a bare FIGURE NUMBER — Typst's default `@` rendering for a labeled
// figure, not the note's title. With the rule applied, it renders the note's
// title instead, linked, and an ordinary `@`-reference to a real figure
// elsewhere passes through unaffected.
Terse form, now that hyperlink is applied as the ref rule: @idea:pinned

A transcluded window of the same note:

#window("pinned")

// Two indexes of the same notes, side by side, because the PAIR is what
// shows the filter's one surprising rule. Unfiltered, "Pinned" sits one
// level down, inside the untitled note that contains it. Filtered to `phd`,
// that parent does not match — so it is pruned and "Pinned" is PROMOTED to
// the top level, rather than left dangling at a depth with no parent above
// it. Both list the whole rookery (the default `scope`), since this
// rookery's other notes live on other vertebrae.
#ideas-outline(title: [Everything])
#ideas-outline(title: [Tagged phd], tagged: "phd")

// The second outline again, spelled through the `target:` front door:
// `#outline(target: core-idea, ..)` forwards its other arguments straight to
// `#ideas-outline` above and renders the same tree.
#outline(target: core-idea, tagged: "phd")

// `from:` — an idea produced out of an antagonism between two others.
// Written BEFORE its own parents, demonstrating that `idea-key` resolves
// against the final registry rather than requiring declaration order.
#idea(<negative-mathematics>, title: [Negative Mathematics],
  from: (<vienna-circle>, <frankfurt-school>))[
  Produced from the tension between the Vienna Circle's formal unity of
  science and the Frankfurt School's critique of instrumental reason, picking
  up the thread again after @idea:vienna-circle.
]

#idea(<vienna-circle>, title: [The Vienna Circle])[
  Logical positivism: science unified under one formal language.
]

#idea(<frankfurt-school>, title: [The Frankfurt School])[
  Critical theory: reason turned against its own instrumental uses.
]

// `descends:` — the ORDERING relation: this idea comes after the ones it
// names. `from:` above is lineage only; the two are independent. Both
// tolerate a target that names no idea.
#idea(<descends-later>, title: [Descends Later],
  descends: <descends-earlier>, from: <not-yet-written>)[
  Waits on the earlier idea.
]

#idea(<descends-earlier>, title: [Descends Earlier])[
  Comes first.
]
