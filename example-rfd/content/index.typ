= Requests for Discussion

#let render(rows) = {
  let rows = rows.sorted(key: r => r.data.number)
  table(
    columns: 4,
    [*Number*], [*Title*], [*State*], [*Authors*],
    ..rows.map(r => (
      hyperlink(r.name)[#r.data.number],
      r.text,
      r.data.state,
      r.data.authors.join(", "),
    )).flatten(),
  )
}

#context ideas-view(tagged: "rfd", body: false, render)
