// Emits `events()` for two plain notes, as a `<rookery-events>` beacon that
// `scripts/validate_schemas.py` queries and validates against core's schema.
#import "/src/lib.typ": *

#show: rookery

#idea(<events-first>, title: [First note], tags: ("a",))[Body of the first note.]
#idea(<events-second>, title: [Second note])[Body of the second note.]

#context [#metadata(events()) <rookery-events>]
