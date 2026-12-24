// Emits `events()` for three todos as a `<rookery-events>` beacon that
// `scripts/validate_schemas.py` queries and validates against core's schema
// plus the todo and dated kinds.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": events, rookery

#show: rookery

#todo("open-bug", priority: 3, type: "bug")[An open bug.]
#todo("closed", done: datetime(year: 2026, month: 8, day: 25))[A closed todo.]
#todo("due", deadline: datetime(year: 2026, month: 9, day: 1))[A todo with a deadline.]

#context [#metadata(events()) <rookery-events>]
