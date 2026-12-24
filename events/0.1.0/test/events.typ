// Emits `events()` for each shape of the `event` tag as a `<rookery-events>`
// beacon that `scripts/validate_schemas.py` queries and validates against core's
// schema plus the event kind.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": idea, events, rookery

#show: rookery

#let at(h, m) = datetime(year: 2027, month: 3, day: 4, hour: h, minute: m, second: 0)

#event("instant", at(16, 0))[An instant.]
#event("talk", at(16, 0), duration: duration(hours: 1), where: "Room 201", who: <ada>, status: "tentative")[A talk.]
#event("conference", datetime(year: 2027, month: 6, day: 10), duration: duration(days: 3), where: ("Lisbon", "online"), zone: "AoE")[Days.]
#event("seminar", at(9, 30), duration: duration(minutes: 75), zone: "Europe/Lisbon",
  repeat: (every: "week", on: ("mo", "we"), until: datetime(year: 2027, month: 12, day: 10)),
  except: (datetime(year: 2027, month: 11, day: 25),))[Weekly.]
#event("standup", at(9, 0), duration: duration(minutes: 15), repeat: "daily")[Daily.]
#idea("ada")[Ada.]
#idea("plain")[No event.]

#context [#metadata(events()) <rookery-events>]
