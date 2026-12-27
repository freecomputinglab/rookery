// A pinboard over the notes tagged `person`, arranged by hand.
#import "@rookery/core:0.2.2": ideas
#import "@rookery/pinboard:0.2.3": pinboard
#set document(title: "Board")

= Board

Drag the cards to arrange the people.

#context pinboard(id: "people", notes: ideas(tagged: "person"))
