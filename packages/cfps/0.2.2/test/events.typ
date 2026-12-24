// Emits `events()` for a venue and a cfp at it as a `<rookery-events>` beacon
// that `scripts/validate_schemas.py` queries and validates against core's
// schema plus the todo, cfp and dated kinds.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": events, rookery

#show: rookery

#let KINDS = (job: (sort: "job", ladder: (transit: ("submitted",), terminal: ("offered", "rejected"))))

#let cfp = cfps(kinds: KINDS).cfp

#venue("acme", call: "https://acme.example/jobs")[A venue.]
#cfp("acme-2026", kind: "job", venue: "acme", deadline: datetime(year: 2026, month: 9, day: 1), today: datetime(year: 2026, month: 6, day: 15), apply: "https://acme.example/apply")[A call.]

#context [#metadata(events()) <rookery-events>]
