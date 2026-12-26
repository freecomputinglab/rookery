// A pinboard over the notes tagged `bed`.
#import "@rookery/core:0.2.2": ideas
#import "@rookery/pinboard:0.2.3": pinboard
#set document(title: "Board")

= Board

Drag the cards to arrange the beds.

#context pinboard(id: "beds", notes: ideas(tagged: "bed"))
