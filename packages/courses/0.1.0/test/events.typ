// Emits `events()` for one course minted from the sample fixture, as a
// `<rookery-events>` beacon that `scripts/validate_schemas.py` queries and
// validates against core's schema plus the course kind.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": rookery, events

#show: rookery

#course(json("/test/fixtures/sample.json"))

#context [#metadata(events()) <rookery-events>]
