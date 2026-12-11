#set document(
  title: "Rookery - @rookery/slipshow",
  date: datetime(year: 2026, month: 8, day: 20),
)

#idea(<rookery-slipshow>, tag: "package", title: [`@rookery/slipshow`])[
  Renders a set of ideas as an endlessly scrolling presentation, with a camera that moves between slips rather than cutting from one slide to the next.

  A slip is an idea, so a deck is a query over ideas.

  ```typ
  #import "@rookery/core:0.2.0": rookery
  #import "@rookery/slipshow:0.2.0": slip, slipshow
  #show: rookery

  #slip("opening")[Welcome. This deck has three slips and no options.]
  #slip("middle")[Each `#slip` is a note the deck below queries by tag.]
  #slip("closing")[The end.]

  /* Queried decks sort on the slip-order tag, and take order: "created" or an
     explicit list of names instead. Give a deck a query or a list of slips, as
     a deck given both, or neither, panics rather than guessing. */
  #slipshow(tags: "slip")
  ```

  == Ordering the deck by hand

  The other route hands the deck its slips directly, in the order they should be read.
  These are already ordered, so passing `order:` alongside them is an error rather than a redundancy.

  ```typ
  #slipshow(slips: (
    slip("intro", title: [Welcome], fullscreen: true)[The opening slip.],
    slip("closing")[The last one.],
  ))
  ```

  == Moving the camera

  Name what the camera does arriving at a slip, per deck or per slip.
  The camera is HTML, so on a paged target every slip prints in order, without reveal, rows or backgrounds.

  ```typ
  /* reveal: false renders the whole deck up front instead of one slip at a
     time, and background: takes a Typst value rather than a path string. */
  #slipshow(tags: "slip", enter: "scroll", reveal: false)
  #slip("cover", enter: "jump", background: image("cover.png"))[..]
  ```

  == `#slip` in full

  A `#slip` is an `#idea` with presentation options folded into its tags, which is the one field a tag-queried deck can see, since the deck never sees the call site itself.
  Everything `#idea` accepts still works (`title`, `created`, `display-tags` and the rest), and so do its three id forms: `#slip[..]`, `#slip("intro")[..]` and `#slip(<intro>)[..]`.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Parameter], [Default], [What it sets]),

    [`fullscreen`], [`false`], [Stretches the slip to at least the viewport height and centres its content in it.],
    [`join`], [`false`], [Removes the gap between this slip and the one above it.],
    [`over`], [`false`], [Draws the slip on top of the one before it. See below.],
    [`replace`], [`false`], [Once revealed, takes the place of the slip before it. See below.],
    [`background`], [`none`], [A colour, gradient or image for this slip. See Backgrounds.],
    [`enter`], [`none`], [Overrides the deck's camera action for this slip.],
    [`transition`], [`none`], [`"fade"` or `"none"`, overriding the deck's.],
    [`order`], [`none`], [An integer sort key, read by a deck that orders on `"slip-order"`.],
    [`class`], [`none`], [Appended to the class list of the slip's `<section>`.],
    [`row`], [`none`], [Consecutive slips sharing a value sit side by side in one row.],
    [`max-width`], [`none`], [A length, a ratio or a raw CSS string. It sets `max-width`, never `width`, so a narrow slip stays narrow.],
    [`steps`], [`false`], [`true`, or a heading selector. See below.],
    [`wrap`], [`it => it`], [A function applied to the body.],
    [`tags`], [`none`], [Your own tags, merged last, so a key you name wins over the slip's own.],
    [`exclude-tags`], [`()`], [Forwarded to `#idea`. See below.],
    [`display-frame`], [`false`], [Core's switch for the card's left rule, with its default inverted.],
    [`display-name`], [`false`], [Core's switch for the `[idea:<name>]` permalink, inverted likewise.],
  )

  `fullscreen`, `enter`, `order`, `class` and `row` are type-checked at the call site and panic naming the bad value.
  `background` is the exception: it is only read where the slip renders, so a bad one builds until the deck reaches it.

  A slip is bare wherever it renders, here as well as inside a deck.
  A `#slip` written on a page usually appears twice, once where you wrote it and once inside the deck that queries it back, and the two copies should look alike.
  Pass `display-frame: true` or `display-name: true` to get core's card back for one slip.

  === Stepping through a body

  `steps: true` makes one slip per row of the body, each joined to the one above, so a single piece of prose or algebra reveals a row at a time.
  The result goes straight into a `slips:` array, or onto a page a queried deck reads from.

  ```typ
  #slip("derivation", steps: true, $ a &= b \ &= c $)
  #slip("prose", steps: true)[
    First paragraph.

    + one
    + two
  ]
  ```

  A body that is one block equation splits at its `\`s, and each row is a band of the whole equation, so every row keeps the equation's width and the alignment of its `&`s.
  Anything else splits at paragraph breaks, with each list or enum item a row of its own (an enum item keeps its number).
  Ids run `derivation`, `derivation-step-2`, `derivation-step-3`.
  `title:` goes to the first row only, `join:` sets the first row and leaves the rest joined, and every other option goes to every row.
  Each row carries a valued `slip-step` tag with its position, so rows sharing an `order:` stay in row order.

  `steps:` also takes `heading.where(level: N)`, which splits at those headings instead; content before the first match is a step of its own.
  That mode does not split equations or list items.

  ```typ
  #slip(steps: heading.where(level: 3))[
    === What is code?
    === What is literature?
  ]
  ```

  `slip-rows(body)` returns the rows themselves, and `equation-rows` and `equation-band` are public too, for building your own slips.

  === Showing a body through `wrap:`

  Styling set around a `#slip` call does not reach the copy a queried deck re-renders from the registry.
  A show rule the slip needs therefore goes in `wrap:`, which is applied to the body of every row.

  ```typ
  #slip("loud", wrap: it => { set text(fill: red); it })[Shown in red in both copies.]
  ```

  === Overlays and replacements

  `over: true` draws a slip exactly on top of the one before it, for emphasis: re-draw the slip you have just shown with one phrase in colour, and it covers the old one.
  A slip and its overlays form a stack, and an overlay should be no taller than what it covers.
  After a `steps: true` slip an overlay covers all of its rows at once, and `slip-rows(body).join()` re-draws them to match.
  An overlay is transparent unless you give it a `background:`, and it enters with `stay`, so the camera does not move.

  ```typ
  #let eq = $ "short" &-> "a" \ "much longer left side" &-> "b" $
  #slipshow(slips: (
    slip("rows", steps: true, eq),
    slip("rows-gold", over: true, {
      show "b": set text(fill: rgb("#c08000"))
      slip-rows(eq).join()
    }),
  ))
  ```

  `replace: true` joins the same stack but hides everything before it once revealed, and sits in normal flow, so it can be any height.
  Going back brings the earlier slips back.

  ```typ
  #slipshow(slips: (
    slip("claim")[The short version.],
    slip("claim-long", replace: true)[The long version, which needs more room.],
  ))
  ```

  Both panic with no slip before them, and with `steps: true` on the same slip.
  With no controller revealing slips (JavaScript off, or `reveal: false`), every slip in the stack shows in turn.

  === Excluding tags

  `#slip` calls the `idea` it binds from core's own scope, so a project's own `idea` bound with `exclude-tags:` does not reach it.
  Bind both constructors to the same list.

  ```typ
  #import "@rookery/core:0.2.0": idea as _idea
  #import "@rookery/slipshow:0.2.0": slip as _slip

  #let EX = ("protected",)
  #let idea = _idea.with(exclude-tags: EX)
  #let slip = _slip.with(exclude-tags: EX)
  ```

  == `#slipshow` in full

  A deck resolves its slips from exactly one of two routes, `slips:` for an array you have already ordered or `tags:` and `where:` for a query over the registry, and panics if given both or neither.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Parameter], [Default], [What it sets]),

    [`slips`], [`none`], [An array of rendered slips, note names (strings or labels), or a mix.],
    [`tags`], [`none`], [A tag name, an array of them, or a predicate over a note's tag dictionary.],
    [`where`], [`none`], [A predicate over the whole registry row.],
    [`match`], [`"any"`], [`"any"` or `"all"`, for an array given to `tags:`.],
    [`order`], [`"slip-order"`], [`"slip-order"`, `"created"`, an array of names, or a key function.],
    [`reverse`], [`false`], [Reverses the keyed rows.],
    [`row`], [`none`], [A key function grouping slips into rows.],
    [`class`], [`none`], [A key function giving each slip a class.],
    [`edges`], [`none`], [A key function naming the slips each slip points at.],
    [`enter`], [`"scroll"`], [The deck's default camera action.],
    [`transition`], [`none`], [`"fade"` or `"none"`.],
    [`reveal`], [`true`], [Whether the deck opens empty and grows one slip per advance.],
    [`open`], [`false`], [Enters the deck on load, on its first slip.],
    [`display-frame`], [`false`], [Core's chrome switch, inverted.],
    [`display-name`], [`false`], [Core's chrome switch, inverted.],
    [`display-label`], [`false`], [Core's chrome switch, inverted.],
    [`foldable`], [`false`], [Whether a slip is a `<details>` that can be folded shut.],
    [`reserve-title`], [`false`], [Whether a titleless slip keeps a blank line for a title.],
    [`backlink`], [`false`], [Whether the deck counts as a link to the notes it shows.],
  )

  === Choosing slips

  An entry in `slips:` is either already-rendered `#slip` content or a note name that resolves in the registry, and the array may mix the two.
  A name matching nothing panics rather than being skipped, because a named slip is an assertion about what the deck contains, and a dropped slide should stop the build.
  `order:` and `reverse:` panic alongside `slips:`, since the array is already in the order you wrote it.

  ```typ
  #slipshow(slips: (
    slip("intro", title: [Written in the order it runs], fullscreen: true)[Opening.],
    "a-note-authored-elsewhere",
    slip("centred", enter: "center")[Overrides the deck default for one slip.],
  ))
  ```

  Pass names, not `window(name)`.
  A `#window` wraps its body in a `context` block, which is opaque until evaluated, so every `#slip` option inside it is silently dropped; a bare name defers rendering until `#slipshow` can read the options straight off the registry row.

  The query route takes `tags:` and `where:` together.
  `tags:` runs first as core's own cheap filter, and `where:` narrows what survives it.

  ```typ
  #slipshow(tags: "slip")
  #slipshow(tags: ("slip", "demo"), match: "all")
  #slipshow(tags: t => "slip" in t and "slip-fullscreen" in t)
  #slipshow(where: r => r.page == "methods")
  #slipshow(tags: "slip", where: r => r.created != none)
  ```

  A `where:` predicate sees the whole row: `id`, `name`, `title`, `text`, `label`, `tags`, `tags-dict`, `body`, `href`, `page` and `created`.
  That reaches what tags cannot, selecting by date, page, title text or body.
  `match:` is ignored when `tags:` is a function.

  === Ordering

  `order:` takes four forms, all sorted through the same tie-break.
  An array of names sorts by position; `"created"` by the row's date; `"slip-order"`, the default, by the note's own `slip-order` tag; and a key function `row => key` is called once per row over the whole row, returning an `int`, `float`, `str` or `datetime`, the same type for every row.
  A row with no key (an unnamed position, no date, a function returning `none`) goes last in id order, whatever `reverse:` says, so an undated note in a reverse-chronological deck stays at the end.

  === Rows, classes and edges

  `row:`, `class:` and `edges:` are key functions for what a slip's own call site cannot know, because they are computed from something outside the note.
  Each is called once per row over the whole registry row, and each composes with either route, since none of them selects or reorders anything.

  `row:` returns an `int` or `none` and groups consecutive slips into one `div.slip-row`, overriding the slip's own `row`.
  Sort with `order:` too, so a row's members sit adjacent.
  `class:` returns a string, or several space-separated, and beats a note's `slip-class` tag by key presence: a function answering `none` means no class, not a fallback.
  `edges:` returns an array of note names, as strings or labels, and the deck draws a curve from each slide to the slides it names (see Styling).
  A name the deck does not show is dropped, not an error, because a deck is often a slice of a larger graph.

  ```typ
  #context {
    let layer = layer-of(todo-graph())   // from @rookery/todos
    slipshow(tags: "todo", row: r => layer.at(r.name, default: none), order: r => r.label)
  }
  ```

  === Camera and reveal

  `enter:` is the deck's default camera action, one of the nine listed under Keyboard and mouse controls.
  `transition: "fade"` fades a slip in as it appears, going forward only; a slip's own `transition:` overrides it, `"none"` included.

  By default a deck opens empty.
  The first advance puts up the first slip, the second the second, and `←` takes a slip away again, so the page is exactly as long as the slips on it.
  A hidden slip is `display: none` rather than hidden in place; otherwise a twenty-slip deck would open as one screen of content and nineteen of blank page.
  Opening on a `#slip-<id>` fragment reveals everything up to that slip, so a permalink into the middle still lands with the run-up in place.

  `reveal: false` renders the whole deck up front.
  `open: true` starts the deck on its first slip without waiting for a keypress, which suits a page that is nothing but its deck.
  A click cannot start a revealing deck, since an empty deck has no area to click; the first move comes from the keyboard.
  The hiding is done by the script, not the markup, so a reader whose JavaScript never ran gets the whole deck.
  A PDF prints every slip regardless.

  === Chrome

  A queried slip is transcluded through `#window`, so it would arrive as a full core card.
  `#slipshow` passes core's chrome switches with their defaults inverted: `display-frame: false` drops the left rule and indent, `display-name: false` drops the `[idea:<name>]` permalink and with it the hat, and `display-label: false` drops the title derived from a note's first line, while an authored title still shows.
  `foldable: false` removes the `<details>` so a stray click cannot fold a slide shut, and `reserve-title: false` removes the blank line above a titleless slide.
  The hover tint stays at core's default.

  ```typ
  #slipshow(tags: "slip", display-frame: true)
  ```

  The cost is that the permalink is the only way to discover an auto-generated id, so name the slips you want linkable.
  Only the query route sees these arguments; an already-rendered `#slip` in a `slips:` array was rendered before the deck saw it, and carries whatever its own call asked for.

  `backlink: false` stops a deck counting as a link to the notes it shows.
  A deck is a view of notes that live elsewhere, and left announcing, a page of twenty queried notes would appear in twenty notes' Backlinks.
  Pass `true` for an index page or a reading list, whose point is to link.
  An entry in a `slips:` array that is already rendered never announced anything, so this only affects the query route and named entries.

  == The `a&b` query language

  `tags:` accepts a predicate, which is the way in for a full boolean grammar over tags.
  The grammar lives in `@rookery/search`; `@rookery/slipshow` needs only the function shape and does not import it.

  ```typ
  #import "@rookery/search:0.2.0": parse-tag-query, eval-tag-query
  #slipshow(tags: t => eval-tag-query(parse-tag-query("a&b").rpn, t.keys()))
  ```

  Pass `t.keys()` and not `t`: the predicate receives the tag dictionary, while `eval-tag-query` walks an array of names, and handing it the dictionary fails the compile with `type dictionary has no method 'any'`.
  Without `@rookery/search` you still have `slips:`, `order:`'s array and function forms, and core's `match: "any"` and `"all"`.

  == The tag surface

  Every `#slip` option lives in the note's tag dictionary, so it can be filtered and styled with no special-casing.
  The flat keys are present or absent, render as a pill under `display-tags: true`, and put an `.idea-tag-<key>` class on whatever renders the slip, on both routes.

  #table(
    columns: (auto, 1fr),
    table.header([Key], [Set by]),

    [`slip`], [Every `#slip`, or `#idea(tags: ("slip": none))` by hand. It is the key a deck's `tags:` query filters on.],
    [`slip-fullscreen`], [`fullscreen: true`],
    [`slip-join`], [`join: true`],
    [`slip-over`], [`over: true`],
    [`slip-replace`], [`replace: true`],
    [`slip-enter-<action>`], [`enter: <action>`, one of the nine camera actions],
  )

  The valued keys carry no pill: `slip-background`, `slip-order`, `slip-class`, `slip-row`, `slip-max-width`, `slip-transition` and `slip-step`.
  Core's `#ideas(tagged:)` and `#window(tagged:)` filter on all of them, and so does `@rookery/search`, so `tags:slip-fullscreen` finds every fullscreen slip in a rookery.
  Code that walks `ideas(values: true)` itself can use the accessors `is-slip`, `is-fullscreen`, `enter-of`, `background-of`, `order-of`, `class-of`, `row-of`, `max-width-of`, `transition-of` and `step-of`, each taking the tag dictionary (`row.tags-dict`), not a name.

  == Backgrounds

  `background:` takes a Typst value, never a path string.

  ```typ
  #slip(background: rgb("#eef4ea"))[A solid colour.]
  #slip(background: gradient.linear(blue, purple))[A gradient.]
  #slip(background: image("cover.png"))[An image.]
  ```

  A colour becomes an inline `background` on the slip's `<section>`.
  A gradient is translated stop for stop and angle for angle, in linear, radial and conic forms, keeping its colour space where CSS has an equivalent (`oklab`, `oklch`, `rgb`, `hsl`) and falling back to sRGB where it does not.
  An image becomes a `div.slip-bg` layer, the section's first child, around the `<img>` Typst exports.
  Anything else panics naming the value, and a bare string gets a hint (`image("cover.png")`, not `"cover.png"`).

  The image is a layer because an inline `style` has nowhere to put a path that resolves at every depth of a site.
  Typst inlines an `image` as a base64 `data:` URI, so the bytes live inside the page and you need no `copy` glob for them.

  == Keyboard and mouse controls

  #table(
    columns: (auto, 1fr),
    table.header([Input], [What it does]),

    [`→` `↓` `Page Down` `Space`], [Advance to the next slip.],
    [`←` `↑` `Page Up`], [Go back to the previous slip.],
    [`Home`], [Jump to the first slip.],
    [`End`], [Jump to the last slip, revealing the whole deck.],
    [`Esc`], [Unfocus: return the camera to where it was before the last `focus`. Repeated focuses undo in reverse; a no-op if none happened.],
    [`f`], [Toggle the browser's fullscreen. Where the browser refuses (iPhone Safari allows it for video alone) nothing happens.],
    [click inside the deck], [Advance to the next slip.],
  )

  The nine camera actions, for `enter:` and `slip-enter-<action>`, are `scroll`, `up`, `down`, `center`, `focus`, `left`, `right`, `center-x` and `stay`.
  `stay` leaves the camera where it is.

  Shortcuts are ignored while a modifier is held and while focus is in an `<input>`, a `<textarea>` or a `contenteditable` element.
  A click on a link, `summary`, `button`, `input`, `select`, `textarea` or `label` does not advance the deck.
  There is no click-to-go-back, no scroll-wheel binding and no drag, and ordinary scrolling works as on any page.

  The camera does not move on page load unless the URL carries a `#slip-<id>` matching one of the deck's slips, since the page above the deck is the reader's until they press something.
  The first press then lands on the slip already current, not the one after it.
  The camera jumps rather than animates under `prefers-reduced-motion: reduce`, and every move is clamped to what the document can show.

  == Styling

  The package stylesheet loads once you import `@rookery/slipshow` directly, and your own rules layer on top the ordinary rheo way, as one more stylesheet in `rheo.toml`.

  ```toml
  [[html.assets]]
  css_stylesheet = "style.css"
  ```

  A slip has no padding and no margin by default, so it is exactly its card, and the gap between two slips is whatever core already gives two cards.
  Three custom properties move that, set on `.slipshow` or anywhere above it.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Property], [Default], [What it sets]),

    [`--slip-pad`], [`0`], [The slip's `padding`, and so how far a `background:` extends past the content.],
    [`--slip-gap`], [`0`], [The slip's `margin-bottom`. `join: true` zeroes it for one pair.],
    [`--slip-scroll-margin`], [`1.5rem`], [How far above the viewport's top edge a scroll lands a slip.],
    [`--slip-rule-width`], [`0`], [The slip's `border-inline-start-width`.],
    [`--slip-rule-color`], [`transparent`], [The slip's `border-inline-start-color`.],
    [`--slip-rule-gap`], [`0`], [`padding-inline-start`, between the rule and the content.],
    [`--slip-edge-width`], [`--slip-rule-width`], [The stroke width of an `edges:` curve.],
    [`--slip-edge-opacity`], [`0.85`], [The opacity of an `edges:` curve.],
  )

  ```css
  .slipshow {
    --slip-pad: 3rem 1.5rem;
    --slip-gap: 3rem;
  }
  ```

  The default is zero because a revealing deck is walked a slip at a time, and a frame sized for a page of slips reads, on a page of one, as a screen of empty space.
  `--slip-scroll-margin` stays a real number for the opposite reason: the `up` and `left` actions land a slip's top at the viewport's edge, and without it the card would butt against the window.
  The rule properties are inert until set, and exist so a package such as `@rookery/todos` can colour a slip's edge by its own vocabulary, which the card's own border, owned by core, cannot be made to do.

  The markup is `div.slipshow`, `section.slip`, `div.slip-row[data-row]` and `div.slip-bg`, with `data-enter`, `data-reveal`, `data-index` and `data-row` on them.
  The script adds two classes at runtime: `slipshow-revealing` on the deck once the controller is alive, and `slip-revealed` on each slip up to the current one.
  Overriding `.slipshow-revealing .slip:not(.slip-revealed)` changes what an unreached slip looks like, dimmed instead of gone, say.
  To reach a card or window inside a slip, select on `[data-rookery="box"]` or `[data-rookery="window"]`, not `.idea-box`: the attributes are core's stable hook and the classes its renameable one.

  === Connector curves

  A deck whose slides declare `edges:` draws one curve per edge, from the bottom of the source slide's left rule to the top of the target's, stroked with a gradient from the source rail's colour to the target's.
  The colours are read off each rail's resolved `border-inline-start-color`, so the package names no status of its own.
  The layer is drawn by script; without JavaScript you get the rails and no curves, and `data-slip-edges` is in the markup either way.
  An edge is not drawn to an endpoint the reveal has not shown yet, nor between two slides in the same row, where a curve would contradict the layout.
  A row scrolls horizontally and the layer spans every row, so a curve across a scrolled row is drawn in full rather than clipped.
]
