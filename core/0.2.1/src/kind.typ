// rookery — kinds of idea. A package that defines a kind ships a
// `schema.json` whose `$defs/<kind>` constrains that kind's tags, and loads it
// with `kind(json("../schema.json"), "<kind>")`. The result is passed to
// `#idea(kind: ..)`, which records its id on the note.
//
// This file imports nothing from the idea, data or serial modules, so each of
// them may import it.

#let IDEA-SCHEMA-ID = json("../schema.json").at("$id")

// `standard` is `none` or a function `row => dictionary`, the converter to the
// kind's open standard.
#let kind(schema, name, standard: none) = {
  assert(
    type(schema) == dictionary and type(schema.at("$id", default: none)) == str,
    message: "@rookery/core: kind needs a schema dictionary with a string `$id` — got " + repr(schema),
  )
  let declared = schema.at("x-rookery", default: (:)).at("kinds", default: (:))
  assert(
    name in declared,
    message: "@rookery/core: kind " + repr(name) + " is not listed in the schema's `x-rookery.kinds`",
  )
  assert(
    type(declared.at(name)) == dictionary and type(declared.at(name).at("tag", default: none)) == str,
    message: "@rookery/core: kind " + repr(name) + " needs a string `tag` in `x-rookery.kinds`",
  )
  assert(
    name in schema.at("$defs", default: (:)),
    message: "@rookery/core: kind " + repr(name) + " has no `$defs` entry in the schema",
  )
  assert(
    standard == none or type(standard) == function,
    message: "@rookery/core: kind's `standard` must be none or a function — got " + repr(standard),
  )
  (id: schema.at("$id") + "#/$defs/" + name, tag: declared.at(name).tag, standard: standard)
}
