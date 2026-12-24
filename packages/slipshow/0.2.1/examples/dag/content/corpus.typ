// Fourteen todos, each with a PINNED name, telling one story — organizing a
// retreat — so the graph below is shaped like a real project's rather than a
// synthetic chain. It is four levels deep, and this file's shape is what
// every page reading it renders:
//
//   level 0 (5)  `kickoff` and four unrelated standalone todos beside it —
//                one CLOSED (`retire-legacy`), one with a DANGLING dep
//                (`note-onboarding`, which names a note that does not
//                exist — see `@rookery/todos`' `graph.typ` line 62 for why
//                that is not an error), and two ordinary open todos. None of
//                the five is blocked, so these are the walk's roots and the
//                todos `direction: "across"` puts in one row.
//   level 1 (4)  `audit-logs`, `collect-data`, `review-budget`, and
//                `draft-notes` all depend on `kickoff` and on nothing from
//                each other — the WIDE sibling group this whole example
//                exists to prove, so several unrelated todos releasing off
//                one parent sit BESIDE each other rather than in a list.
//                Priorities 3, 3, 1 and none (unprioritised) so the sibling
//                ordering — priority descending, then name, unprioritised
//                last — is visible rather than accidental.
//   level 2 (3)  each depends on two level-1 todos.
//   level 3 (2)  each depends on two level-2 todos.
//
// NO TODO CARRIES A ROW TAG: the row a todo joins is derived from the graph
// above, not authored — `content/index.typ` is one `#todo-slipshow` call and
// nothing else. `slip-max-width` stays a tag here, since which todos are
// worth capping is a presentation choice this file makes, not something the
// graph derives.
#import "lib.typ": template, todo
#show: template

= The corpus

Fourteen todos for one retreat, authored once here. `content/index.typ`,
`content/open-only.typ` and `content/wide.typ` all read this same graph —
nothing below is rendered specially.

#todo(
  "kickoff", title: [Kick off the retreat], priority: 4,
  tags: (slip-max-width: 18em),
)[
  Pick a date, book the venue, and tell everyone it is happening.
]

#todo(
  "retire-legacy", title: [Retire the legacy signup form], priority: 0,
  done: datetime(year: 2026, month: 1, day: 10),
  tags: (slip-max-width: 18em),
)[
  The old paper signup sheet is finally gone — everyone signs up online now.
]

#todo(
  "note-onboarding", title: [Draft onboarding notes], priority: 2,
  descends: ("legacy-import",),
  tags: (slip-max-width: 18em),
)[
  Meant to carry over the attendee list the old signup form kept, but that
  form (`legacy-import`) was never itself a todo in this rookery — a typo or
  a note pinned on a page outside the spine, either way this dep resolves to
  nothing and stays a todo the graph cannot place.
]

#todo(
  "renew-lease", title: [Renew the venue lease], priority: 2,
  tags: (slip-max-width: 18em),
)[
  The venue's lease on the retreat hall expires the week before the retreat
  does, so this has to close before travel is booked.
]

#todo(
  "sync-calendar", title: [Sync the shared calendar], priority: 1,
  tags: (slip-max-width: 18em),
)[
  Everyone's calendar invite should show the same dates, room, and dial-in.
]

#todo(
  "audit-logs", title: [Audit the registration logs], priority: 3,
  descends: ("kickoff",),
  tags: (slip-max-width: 24em),
)[
  Check the registration system for duplicate or bounced signups before
  anyone downstream builds a headcount on top of it.
]

#todo(
  "collect-data", title: [Collect attendee dietary data], priority: 3,
  descends: ("kickoff",),
  tags: (slip-max-width: 24em),
)[
  A short form asking every attendee about allergies and preferences, closed
  a week before catering needs numbers.
]

#todo(
  "review-budget", title: [Review the catering budget], priority: 1,
  descends: ("kickoff",),
  tags: (slip-max-width: 24em),
)[
  Last year's per-head catering cost, checked against this year's quote
  before anyone commits to a headcount.
]

#todo(
  "draft-notes", title: [Draft the welcome notes],
  descends: ("kickoff",),
  tags: (slip-max-width: 24em),
)[
  A page handed out at check-in: schedule, wifi password, where the bathrooms
  are. Nobody has claimed it yet, so it carries no priority at all — and it
  is exactly the todo that has to sort LAST among its four siblings, not
  first, for that reason.
]

#todo(
  "compile-summary", title: [Compile the attendee summary], priority: 3,
  descends: ("collect-data", "draft-notes"),
  tags: (slip-max-width: 24em),
)[
  One page combining the dietary form's results with whatever the welcome
  notes already promise attendees, so catering and the door desk read the
  same numbers.
]

#todo(
  "merge-results", title: [Merge the audit and dietary results], priority: 2,
  descends: ("audit-logs", "collect-data"),
  tags: (slip-max-width: 24em),
)[
  One clean roster: the audited registration list joined against who
  actually answered the dietary form.
]

#todo(
  "publish-report", title: [Publish the budget report], priority: 2,
  descends: ("review-budget", "draft-notes"),
  tags: (slip-max-width: 24em),
)[
  The reviewed catering budget, written up alongside the welcome notes'
  headcount assumptions, for whoever signs the final cheque.
]

#todo(
  "ship-final", title: [Ship the retreat pack], priority: 4,
  descends: ("merge-results", "publish-report"),
  tags: (slip-max-width: 45%),
)[
  The roster and the budget report, bundled into one pack and sent to the
  venue and the caterer.
]

#todo(
  "sign-off", title: [Sign off the retreat plan], priority: 2,
  descends: ("compile-summary", "publish-report"),
  tags: (slip-max-width: 45%),
)[
  A last read of the attendee summary against the budget report before
  travel gets booked against either one.
]
