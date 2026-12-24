// The one place the package is configured, applied by both vertebrae.
//
// `#show: rookery` is per-FILE — an import cannot install it for another file —
// so a project that wants one configuration wraps it once here and every
// vertebra applies the wrapper. Same reason `rookery.ohrg.org` does it.
#import "@rookery/core:0.2.1": rookery
#import "@rookery/core:0.2.1": idea as _idea

// ---- THE PROJECT-SIDE EXCLUSION PATTERN, and why ONE binding is enough -----
//
// `exclude-tags` is an argument on `#idea`, not a `rookery.with()` knob, because
// its gate has to run with no `#context` — see `_resolve-excluded` in the
// package's `src/base.typ` for the whole reasoning. A project therefore binds it
// once here, in the same file that already owns the configuration, and every
// vertebra imports the bound versions from here rather than from the package.
//
// A constructor built with `.with()` off the project's OWN bound `idea`
// inherits its `exclude-tags` automatically, because `.with()` chains off
// whatever it is applied to — `note` below is built off the bound `idea`, not
// off the package's own, so the exclusion list is named exactly once. The `as
// _idea` aliasing is what lets the bound name take the obvious spelling
// without shadowing its own right-hand side.
#let EX = ("private",)
#let idea = _idea.with(exclude-tags: EX)
#let note = idea.with(tag: "note")

// The template rookery hands to `.marrow.typ` for each minted note page.
//
// A NAMED TOP-LEVEL FUNCTION, deliberately: the package stores this on a
// document-wide state and `.final()` reads it, so an inline closure built inside
// `demo` below would be a different value per vertebra and whichever file
// happened to be last would win (lib.typ's own warning above
// `_idea-page-template`). The banner is what proves in the output that this
// template ran at all.
// `id` is `none` on ONE minted page: the `ideas/index.html` landing page, which
// is the rookery rather than any one note (and gets `note: (:)` for the same
// reason). A template that assumes a string here fails the build the moment a
// project sets `index-page: true`, so this one branches — which is the shape a
// real project's template wants too.
#let idea-page(id: none, note: (:), doc) = {
  let what = if id == none { [the rookery] } else { [#raw(id)] }
  html.elem("p", attrs: (class: "demo-minted-banner"), [Minted page for #what.])
  doc
}

// Whether rheo is driving this build. `sys.inputs` is global to the
// compile, so this is readable from any scope — the detection every
// Pattern B package uses.
#let under-rheo() = "rheo-context" in sys.inputs

// A link to another VERTEBRA, by page handle. Only rheo publishes a
// handle anchor, so under plain `typst compile` the sentence keeps its
// words and loses its link rather than failing to compile.
#let vertebra-link(handle, body) = if under-rheo() {
  link(label(handle), body)
} else { body }

// `syndicate: true` by default. `--input syndicate-updated=<YYYY-MM-DD>` swaps
// in the dictionary form, whose `updated` function returns that fixed date for
// every note, so `check.sh` can compile the demo a second time and read the
// function's date back out of the beacons.
#let syndicate-cfg = {
  let fixed = sys.inputs.at("syndicate-updated", default: none)
  if fixed == none { true } else {
    let (y, m, d) = fixed.split("-").map(int)
    (updated: _ => datetime(year: y, month: m, day: d))
  }
}

#let demo(doc) = {
  show: rookery.with(
    idea-page-template: idea-page,
    index-page: true,
    syndicate: syndicate-cfg,
    export: true,
    // Themes the `note` tag a demo note already carries, so check.sh can assert
    // that the generated `.idea-tag-<tag>` rules reach the pages `.marrow.typ`
    // mints — `rookery()`'s own emission runs per vertebra and never reaches
    // them.
    theme: (tags-color: (note: rgb("#3366ff"), secret: rgb("#ff0000"))),
    // `secret` is INVISIBLE: no pill, no `idea-tag-secret` class, and — the part
    // only a minted page can prove — no generated rule in the `@layer
    // rookery-tags` block that `.marrow.typ` puts on every page it mints. It is
    // themed just above for exactly that reason: a rule for an invisible tag
    // would be dead CSS and the one place its name still reached the output.
    //
    // `note` stays visible, on the same notes, so every assertion here is a
    // difference between two tags rather than the absence of all of them.
    invisible-tags: ("secret",),
    // `bytes(read(..))`, not a path: Typst resolves a path against the file the
    // `#bibliography` call appears in, and that call lives inside the package.
    // Reading here resolves against THIS file, where `refs.bib` sits.
    bibliography: arguments(bytes(read("refs.bib"))),
  )
  doc
}
