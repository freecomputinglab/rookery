// Two meetings, one before `TODAY` and one after, with the people as notes.
#set document(title: "Meetings")

= Meetings

#idea("ines", title: [Ines Calder], tags: ("person",))[Department chair.]
#idea("tomas", title: [Tomas Reyes], tags: ("person",))[Teaching assistant.]

#meeting(<section-planning>, with: (<ines>, <tomas>), on: datetime(year: 2026, month: 8, day: 18))[
  Agreed the section caps and who grades the problem sets.
]

#meeting(<midterm-review>, with: <ines>, on: datetime(year: 2026, month: 10, day: 15))[
  To review the midterm results.
]
