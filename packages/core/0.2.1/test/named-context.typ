// A named note whose whole body is a `context` inside a `#show` scope still
// mints, so its label resolves.
#import "/src/lib.typ": *
#show: rookery

#ideate(separator: none, title: [Statement], ideate-name("statement") + {
  set heading(offset: 1)
  [
    #show link: it => it
    #context if target() == "paged" [paged] else [web]
  ]
})

See @idea:statement.
