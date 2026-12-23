// A deck drawn from a tag query.
#import "@rookery/slipshow:0.2.2": slip, slipshow
#set document(title: "Deck")

= Deck

#slip("deck-intro", title: [Soil first], fullscreen: true, tags: ("soil-deck",))[A short tour of the garden's soil.]
#slip("deck-compost", title: [Compost], tags: ("soil-deck",))[Three bays: fresh, turning, ready.]
#slip("deck-mulch", title: [Mulch], tags: ("soil-deck",))[Straw after the first frost.]

#slipshow(tags: ("slip", "soil-deck"), match: "all")
