// The lineage as a deck: every note tagged `lineage`, in publication order.
// `lineage` comes from the `keywords` field of each bib entry.
#import "@rookery/core:0.2.2": idea
#import "@rookery/slipshow:0.2.3": slipshow
#set document(title: "Deck")

= Deck

#slipshow(
  tags: "lineage",
  order: r => int(r.tags-dict.at("citation-year")),
)
