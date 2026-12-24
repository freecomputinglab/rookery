// The rendered half of the meeting fixture: the record a meeting opens with.
// `meeting-check.sh` greps what this compiles to.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": idea, rookery

#show: rookery

#idea("doshi-velez-finale", title: [Finale Doshi-Velez])[A person.]

#meeting("held", with: <doshi-velez-finale>, on: datetime(year: 2026, month: 9, day: 10, hour: 16, minute: 0, second: 0),
  duration: duration(hours: 1), where: "Room 201")[
  What was said.
]

#meeting("bare")[Nothing declared.]
