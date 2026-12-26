#import "lib.typ": demo, idea
#import "@rookery/core:0.2.2": labelled, window

#show: demo

= Labels inside an idea body

// The regression fixture for labels inside a body. The body is placed three
// times in this compile — here, on `labelled-note`'s minted page, and in the
// `#window` below — and only this placement keeps its labels: the plain
// `<plain-eg>` and `<plain-fig>`, and the one `labelled` attaches to the figure.
// Every reference resolves here, from every copy.
#idea("labelled-note", title: [Labelled note])[
  #labelled("lbl-eg", figure([Example body content.], caption: [an example]))

  See @lbl-eg for details.

  = Plain anchor <plain-eg>

  #figure([Plain figure.], caption: [a plain label]) <plain-fig>

  Plain labels: see @plain-fig, and #link(<plain-eg>)[the plain anchor].
]

// A second copy of the same body, via `#window` rather than the minted page.
#window(<labelled-note>)

// A `labelled` figure written OUTSIDE any idea body at all, so the fixture
// also proves the helper works at the page's own top level, where there is
// no minted or windowed copy to collide with.
#labelled("lbl-plain", figure([Plain.], caption: [plain]))

See @lbl-plain.
