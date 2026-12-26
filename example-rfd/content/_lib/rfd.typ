// The `#rfd` decorator: a numbered document with a state, authors, labels and
// a discussion link, minted as the note named by its zero-padded number.
#import "/content/_lib/rookery.typ": *

#let STATES = ("prediscussion", "ideation", "discussion", "published", "committed", "abandoned")

#let pad4(number) = {
  let s = str(number)
  "0" * calc.max(0, 4 - s.len()) + s
}

#let rfd(number: none, title: none, state: none, authors: (), labels: (), discussion: none, body) = {
  assert(type(number) == int, message: "#rfd: `number` must be an integer, got " + repr(number))
  assert(
    state in STATES,
    message: "#rfd: `state` must be one of " + repr(STATES) + ", got " + repr(state),
  )
  idea(
    pad4(number),
    title: [RFD #number: #title],
    tags: ("rfd", "state-" + state, ..labels),
    data: (number: number, state: state, authors: authors, discussion: discussion),
  )[
    #html.elem("p", attrs: (class: "rfd-meta"))[
      State: #state. Authors: #authors.join(", ").
      #if labels.len() > 0 [Labels: #labels.join(", ").]
      #if discussion != none [#link(discussion)[Discussion]]
    ]
    #body
  ]
}
