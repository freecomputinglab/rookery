// The rendered agenda: an event, a todo with a deadline and a meeting, each
// through its own kind's converter. `agenda-check.sh` greps what this compiles to.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": idea, rookery
#import "@rookery/todos:0.2.2": todo, TODO-KIND

#show: rookery

#let at(m, d, h, mi) = datetime(year: 2027, month: m, day: d, hour: h, minute: mi, second: 0)
#let day(m, d) = datetime(year: 2027, month: m, day: d)

#idea("ag-ada", title: [Ada])[A person.]
#event("ag-lecture", at(3, 1, 9, 30), duration: duration(minutes: 75), where: "Room 201",
  repeat: (every: "week", on: ("mo", "we"), until: day(3, 10)), except: (day(3, 3),),
  created: day(1, 2), title: [Lecture])[Lecture.]
#todo("ag-essay", deadline: at(3, 8, 17, 0), created: day(1, 2), title: [Essay])[An essay.]
#meeting("ag-meet", with: <ag-ada>, on: at(3, 2, 16, 0), duration: duration(hours: 1))[What was said.]

#agenda(kinds: (EVENT-KIND, TODO-KIND), from: day(3, 1), to: day(3, 9), today: day(3, 2))
