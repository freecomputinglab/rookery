// Two meetings, one before `TODAY` and one after, with the people as notes.
#set document(title: "Meetings")

= Meetings

#idea("ines", title: [Ines Calder], tags: ("person",))[Plot coordinator.]
#idea("tomas", title: [Tomas Reyes], tags: ("person",))[Treasurer.]

#meeting(<spring-planning>, with: (<ines>, <tomas>), on: datetime(year: 2026, month: 5, day: 12))[
  Agreed the bed layout and a budget for lumber.
]

#meeting(<summer-review>, with: <ines>, on: datetime(year: 2026, month: 6, day: 15))[
  To review how the new beds are holding up.
]
