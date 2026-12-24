#import "/src/lib.typ": *
#let t(h, m) = datetime(year: 2027, month: 3, day: 4, hour: h, minute: m, second: 0)
#let _ = event-tags(start: t(9, 0), repeat: (every: "day", until: t(10, 0), count: 3))
