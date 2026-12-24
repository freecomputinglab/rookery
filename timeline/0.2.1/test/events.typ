// Emits `events()` for one dated note and one undated note as a
// `<rookery-events>` beacon that `scripts/validate_schemas.py` queries and
// validates against core's schema plus the dated kind.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": idea, events, rookery

#show: rookery

#dated(idea)("ship", deadline: datetime(year: 2026, month: 9, day: 1))[Ship it.]
#idea("plain")[No timeline.]

#context [#metadata(events()) <rookery-events>]
