#import "/src/lib.typ": *
#let t(h, m) = datetime(year: 2027, month: 3, day: 4, hour: h, minute: m, second: 0)
#let _ = event-tags(start: datetime(year: 2027, month: 1, day: 1), duration: duration(hours: 5))
