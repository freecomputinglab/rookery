// Unit fixture for `occurrences`: recurrence expansion over JSCalendar objects.
// An `assert` that fails fails the compile with a line number.
#import "/src/lib.typ": *

#let at(m, d, h, mi) = datetime(year: 2027, month: m, day: d, hour: h, minute: mi, second: 0)
#let day(m, d) = datetime(year: 2027, month: m, day: d)
#let starts(os) = os.map(o => o.start)

// Weekly on Monday and Wednesday over four weeks: 1 March 2027 is a Monday.
#let lecture = jscal-event("lecture", "Lecture", at(3, 1, 9, 30), duration: duration(minutes: 75),
  zone: "Europe/Lisbon", rules: (jscal-rule((every: "week", on: ("mo", "we"))),), locations: ("Room 201",))
#let four = occurrences(lecture, from: day(3, 1), to: day(3, 28))
#assert.eq(starts(four), (
  at(3, 1, 9, 30), at(3, 3, 9, 30), at(3, 8, 9, 30), at(3, 10, 9, 30),
  at(3, 15, 9, 30), at(3, 17, 9, 30), at(3, 22, 9, 30), at(3, 24, 9, 30),
))
#assert.eq(four.first(), (
  uid: "lecture", type: "Event", title: "Lecture", start: at(3, 1, 9, 30), end: at(3, 1, 10, 45),
  all-day: false, zone: "Europe/Lisbon", locations: ("Room 201",),
))
// The window clips without changing the series.
#assert.eq(starts(occurrences(lecture, from: at(3, 8, 12, 0), to: day(3, 15))), (at(3, 10, 9, 30), at(3, 15, 9, 30)))

// `count` includes the start.
#let three = jscal-event("c", "C", at(3, 1, 9, 0), rules: (jscal-rule((every: "day", interval: 2, count: 3)),))
#assert.eq(starts(occurrences(three, from: day(1, 1), to: day(12, 31))), (at(3, 1, 9, 0), at(3, 3, 9, 0), at(3, 5, 9, 0)))

// A bare-date `until` keeps that day's occurrence, as the export writes it.
#let until = jscal-event("u", "U", at(3, 1, 9, 0), rules: (jscal-rule((every: "week", until: day(3, 15))),))
#assert.eq(until.recurrenceRules.first().until, "2027-03-15T23:59:59")
#assert.eq(starts(occurrences(until, from: day(1, 1), to: day(12, 31))), (at(3, 1, 9, 0), at(3, 8, 9, 0), at(3, 15, 9, 0)))

// An excluded override drops its occurrence; a patching one moves and retitles it,
// and one at no generated start adds an occurrence.
#let patched = jscal-event("p", "P", at(3, 1, 9, 0), rules: (jscal-rule((every: "week", count: 4)),),
  excluded: (at(3, 8, 9, 0),))
#assert.eq(starts(occurrences(patched, from: day(1, 1), to: day(12, 31))), (at(3, 1, 9, 0), at(3, 15, 9, 0), at(3, 22, 9, 0)))
#let patched2 = patched + (recurrenceOverrides: patched.recurrenceOverrides + (
  "2027-03-15T09:00:00": (start: "2027-03-16T14:00:00", title: "Moved", duration: "PT2H"),
  "2027-04-01T10:00:00": (title: "Extra"),
))
#let p2 = occurrences(patched2, from: day(1, 1), to: day(12, 31))
#assert.eq(starts(p2), (at(3, 1, 9, 0), at(3, 16, 14, 0), at(3, 22, 9, 0), at(4, 1, 10, 0)))
#assert.eq(p2.at(1).title, "Moved")
#assert.eq(p2.at(1).end, at(3, 16, 16, 0))
#assert.eq(p2.at(3).title, "Extra")

// Monthly on the 31st skips the months without one.
#let monthly = jscal-event("m", "M", at(1, 31, 9, 0), rules: (jscal-rule("monthly"),))
#assert.eq(starts(occurrences(monthly, from: day(1, 1), to: day(6, 30))), (at(1, 31, 9, 0), at(3, 31, 9, 0), at(5, 31, 9, 0)))

// `byHour` and `byMinute` expand each day; several rules union.
#let hours = ("@type": "Event", uid: "h", title: "H", start: "2027-03-01T09:00:00",
  recurrenceRules: (
    ("@type": "RecurrenceRule", frequency: "daily", byHour: (9, 14), byMinute: (0, 30), count: 4),
    ("@type": "RecurrenceRule", frequency: "weekly", count: 2),
  ))
#assert.eq(starts(occurrences(hours, from: day(1, 1), to: day(12, 31))), (
  at(3, 1, 9, 0), at(3, 1, 9, 30), at(3, 1, 14, 0), at(3, 1, 14, 30), at(3, 8, 9, 0),
))

// An all-day event yields midnights and a day-long span.
#let holiday = jscal-event("hol", "Holiday", day(3, 1), rules: (jscal-rule((every: "year", count: 2)),))
#let hs = occurrences(holiday, from: day(1, 1), to: datetime(year: 2028, month: 12, day: 31))
#assert.eq(starts(hs), (at(3, 1, 0, 0), datetime(year: 2028, month: 3, day: 1, hour: 0, minute: 0, second: 0)))
#assert.eq(hs.first().all-day, true)
#assert.eq(hs.first().end, at(3, 2, 0, 0))

// A Group of one Event and one Task: the Task yields one instance, at its due.
#let course = jscal-group("course", "Course", (
  jscal-event("seminar", "Seminar", at(3, 2, 14, 0), duration: duration(hours: 2), rules: (jscal-rule((every: "week", count: 2)),)),
  jscal-task("essay", "Essay", due: at(3, 5, 17, 0)),
  jscal-task("reading", "Reading"),
))
#let cs = occurrences(course, from: day(3, 1), to: day(3, 31))
#assert.eq(cs.map(o => (o.uid, o.start)), (("seminar", at(3, 2, 14, 0)), ("essay", at(3, 5, 17, 0)), ("seminar", at(3, 9, 14, 0))))
#assert.eq(cs.at(1).type, "Task")
#assert.eq(cs.at(1).end, at(3, 5, 17, 0))
#assert.eq(occurrences(course, from: day(4, 1), to: day(4, 30)), ())

// A rule begun years before the window is walked from near the window, keeping
// its alignment: daily, weekly every second week, monthly and yearly by calendar.
#let old-daily = jscal-event("od", "OD", datetime(year: 2000, month: 1, day: 1, hour: 9, minute: 0, second: 0), rules: (jscal-rule("daily"),))
#let win-from = datetime(year: 2026, month: 3, day: 1)
#let win-to = datetime(year: 2026, month: 3, day: 3)
#assert.eq(occurrences(old-daily, from: win-from, to: win-to).len(), 3)
// Every second week from the start keeps a whole number of fortnights.
#let old-weekly = jscal-event("ow", "OW", datetime(year: 2000, month: 1, day: 1, hour: 9, minute: 0, second: 0), rules: (jscal-rule((every: "week", interval: 2)),))
#let ow = occurrences(old-weekly, from: win-from, to: datetime(year: 2026, month: 3, day: 31))
#assert.eq(ow.len(), 2)
#let old-monthly = jscal-event("om", "OM", datetime(year: 2000, month: 1, day: 31, hour: 9, minute: 0, second: 0), rules: (jscal-rule("monthly"),))
#assert.eq(starts(occurrences(old-monthly, from: datetime(year: 2026, month: 1, day: 1), to: datetime(year: 2026, month: 5, day: 31))).map(d => d.month()), (1, 3, 5))
#let old-yearly = jscal-event("oy", "OY", datetime(year: 2000, month: 2, day: 29, hour: 9, minute: 0, second: 0), rules: (jscal-rule("yearly"),))
#assert.eq(starts(occurrences(old-yearly, from: datetime(year: 2020, month: 1, day: 1), to: datetime(year: 2030, month: 12, day: 31))).map(d => d.year()), (2020, 2024, 2028))
// An override adding an occurrence in the window is kept though it is far from the start.
#let old-ov = old-daily + (recurrenceOverrides: ("2026-03-02T09:00:00": (title: "Special")))
#assert.eq(occurrences(old-ov, from: win-from, to: win-to).at(1).title, "Special")
#assert.eq(calc.rem(int((ow.first().start - datetime(year: 2000, month: 1, day: 1, hour: 9, minute: 0, second: 0)).days()), 14), 0)
