// The RENDERED half of the fixture: the when/where/who block an `#event` opens
// with. `units.typ` asserts values; `check.sh` greps what this compiles to.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": idea, rookery

#show: rookery

#let t(h, m) = datetime(year: 2027, month: 3, day: 4, hour: h, minute: m, second: 0)

#idea("view-ada")[Ada.]
#event("view-talk", t(16, 0), duration: duration(hours: 1), where: "Room 201", who: <view-ada>)[Talk body.]
#event("view-days", datetime(year: 2027, month: 6, day: 10), duration: duration(days: 3), where: "Lisbon")[Days body.]
#event("view-weekly", t(9, 30), duration: duration(minutes: 75), zone: "Europe/Lisbon",
  repeat: (every: "week", on: ("mo", "we"), until: datetime(year: 2027, month: 12, day: 10)),
  status: "tentative")[Weekly body.]
