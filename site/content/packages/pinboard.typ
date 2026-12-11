#set document(
  title: "Rookery - @rookery/pinboard",
  date: datetime(year: 2026, month: 8, day: 20),
)

#idea(<rookery-pinboard>, tag: "package", title: [`@rookery/pinboard`])[
  Arranges ideas as draggable cards on a board that remembers where each one was put, after the structural method of John McPhee, which lays out the components of a piece until a sequence appears among them.

  A board with no arguments is every note in the rookery, as cards.

  ```typ
  #import "@rookery/core:0.2.0": idea, rookery
  #import "@rookery/pinboard:0.2.0": pinboard
  #show: rookery

  #idea("outline", title: [Outline])[..]
  #idea("interview", title: [The interview])[..]

  /* Cards are windows rendered without backlinks, so a board showing the whole
     corpus is a view of the notes rather than forty references to them. */
  #pinboard()
  ```

  == Narrowing and remembering a board

  Pinboard has no query of its own, because rookery already has one.
  Narrow with `ideas(..)` and hand the rows in.
  A caller that narrows this way should query through `#ideas-view` rather than `#ideas()`, for the same incremental-rebuild reason explained on the @idea:ideas-view-reference[`#ideas-view`] reference page.

  ```typ
  #import "@rookery/core:0.2.0": ideas-view

  /* Naming a board gives it a memory. Positions live in the reader's own
     browser under rookery-pinboard:<id>, keyed on each note's registry name, so
     a layout belongs to the reader rather than the document and renaming a
     board starts it empty. */
  #context ideas-view(tagged: "outline", fn: rows => pinboard(id: "outline-board", notes: rows, folded: false))

  /* layout: places a card the board has never seen before, and only such a
     card. Once something has been dragged, neither the layout nor the order of
     ideas(..) moves it again. */
  #pinboard(id: "flow-board", layout: "flow")
  ```

  == Folded and unfolded

  A card is a core `#window`, so it opens and shuts on a click with no JavaScript involved.
  `folded:` is the state a card opens in when the reader has never touched it.
  `true`, the default, gives a board of titles alone, which is the McPhee arrangement: you arrange labels and not prose.
  `false` shows each note's body under its title.

  It is an initial state only.
  A card whose state is already in the reader's store is restored to that, and a reader may open or shut any card whatever this says.

  == Where a new card lands

  `layout:` places a card the store has nothing for, and takes `"stack"` or `"flow"`; anything else is an assertion failure.
  `"stack"`, the default, puts every unplaced card in one column, top to bottom, in the order `ideas()` or `notes:` hands them back, which is the sequence a reader already meets in every other rookery view.
  `"flow"` is the older wrapping grid, laid out left to right and wrapping into rows.

  ```typ
  #pinboard(id: "titles", layout: "flow")
  #pinboard(id: "drafts", folded: false)
  ```

  A card the reader has dragged never moves again.
  A note written since the board was last arranged lands after whatever the store already placed, in the board's `layout:`, and not wherever a full relayout would have put it.

  == Importing both packages

  A project that uses `#pinboard` imports `@rookery/core` and `@rookery/pinboard` together, in its own `.typ` files, as the examples above do.
  The same holds for every `@rookery` package that ships JavaScript.
  Rheo finds a package's assets by scanning a project's own imports and never a package's internal ones, so a board whose page imports only the pinboard would arrive without its script.

  == Styling

  Every card is core's transclusion of the note under it, so it wears core's frame: the left rule, the hat carrying `[idea:<name>]`, and the hover tint.
  Whatever a project sets through `#show: rookery.with(border-color: .., rule-width: .., pad: ..)` themes the board as well as the notes on the page, and there is no second set of properties to keep in step.
]
