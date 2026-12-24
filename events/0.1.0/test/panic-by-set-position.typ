#import "/src/lib.typ": *
#let obj = ("@type": "Event", uid: "x", title: "X", start: "2027-03-01T09:00:00",
  recurrenceRules: (("@type": "RecurrenceRule", frequency: "monthly", byDay: (("@type": "NDay", day: "mo"),), bySetPosition: (1,)),))
#let _ = occurrences(obj, from: datetime(year: 2027, month: 1, day: 1), to: datetime(year: 2027, month: 12, day: 31))
