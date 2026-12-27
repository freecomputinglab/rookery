// One note's rail by name: `timeline-view` over that note's tags from core's
// registry. A name with no note draws nothing.
#import "@rookery/core:0.2.2": tag-data, idea-key
#import "view.typ": timeline-view

#let timeline-view-of(name, today: none, ladder: none) = context {
  timeline-view((:), tag-data().at(idea-key(name), default: (:)), today: today, ladder: ladder)
}
