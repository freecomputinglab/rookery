// `prefix: none`: a note's id is its bare name, and only a label the registry
// holds counts as a link to a note — `a`'s reference to the heading `<sec>`
// must not be taken for one.
#import "/src/lib.typ": *
#show: rookery.with(prefix: none)

#set heading(numbering: "1.")

= Section <sec>

#idea("a")[See @b and @sec.]

#idea("b")[The other note.]

#context {
  let rows = ideas()
  assert.eq(rows.map(r => r.id), ("a", "b"))
  assert.eq(rows.find(r => r.name == "b").id, "b")
  assert.eq(_registry-final().at("a").links, ("b",))
}
