// Two invented RFDs, the second referring to the first.
#import "/content/_lib/rfd.typ": rfd
#import "/content/_lib/rookery.typ": hyperlink
#rfd(number: 9001, title: "Example Process", state: "published", authors: ("A. Writer",), labels: ("process",))[
  Every proposal gets a number, a state and a place to talk about it. This
  document describes how a proposal moves from an idea to a decision.
]

#rfd(number: 9002, title: "Example Follow-up", state: "discussion", authors: ("A. Writer", "B. Reviewer"), discussion: "https://example.com/discuss/9002")[
  This follow-up builds on #hyperlink("9001")[RFD 9001] and proposes a
  change to how states are named.
]
