// Two meetings, one before `TODAY` and one after, with the people as notes.
#set document(title: "Meetings")

= Meetings

#idea("advisor", title: [Dr Amara Osei], tags: ("person",))[Advisor.]
#idea("coauthor", title: [Jun Park], tags: ("person",))[Co-author.]

#meeting(<advisor-draft>, with: (<advisor>,), on: datetime(year: 2026, month: 8, day: 20))[
  Agreed the survey analysis and the shape of the draft.
]

#meeting(<coauthor-sync>, with: (<coauthor>, <advisor>), on: datetime(year: 2026, month: 9, day: 15))[
  To split the figures and settle who writes the related work.
]
