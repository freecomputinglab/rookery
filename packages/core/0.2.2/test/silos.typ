// Named silos, which only exist under `--input rookery-silo=`. The `test`
// recipe in this package's `Justfile` compiles this file with:
//
//   --input rookery-silo=public
//
// Same harness as `inputs.typ`: no runner, `assert.eq` fails the compile with
// a line number, `--features html` mandatory because `/src/lib.typ` reads
// `std.target` at import time.

#import "/src/lib.typ": *

#let silos = (
  public: (tags: ("public",)),
  notes: (kinds: ("note",)),
  private: (fallback: true),
)

#assert.eq(_input-tags("rookery-silo"), ("public",))
// A tag match lands in its silo, which the build admits.
#assert.eq(_silo-excluded(silos, ("public",), (), "a"), false)
// No match falls to `private`, which the build does not admit.
#assert.eq(_silo-excluded(silos, ("draft",), (), "b"), true)
#assert.eq(_silo-excluded(silos, (), (), "c"), true)
// A kind matches by its `$defs` name or its full id.
#assert.eq(_silo-excluded(silos, (), ("https://example.org/k/schema.json#/$defs/note",), "d"), true)
#assert.eq(
  _silo-excluded((notes: (kinds: ("note",)), public: (fallback: true)), (), ("https://example.org/k/schema.json#/$defs/note",), "e"),
  true,
)
#assert.eq(
  _silo-excluded((public: (kinds: ("https://example.org/k/schema.json#/$defs/note",)), private: (fallback: true)), (), ("https://example.org/k/schema.json#/$defs/note",), "f"),
  false,
)
// The first matching entry wins: `public` precedes `notes` here and not below.
#assert.eq(_silo-excluded(silos, ("public",), ("note",), "g"), false)
#assert.eq(
  _silo-excluded((notes: (tags: ("public",)), public: (tags: ("public",))), ("public",), (), "h"),
  true,
)

#show: rookery
#let idea = idea.with(silos: silos)
#idea(<silo-public>, tags: "public")[Published.]
#idea(<silo-untagged>)[Kept back.]

#context {
  let gone = _excluded-ids.final()
  assert("silo-untagged" in gone.map(id => id.split(":").last()), message: repr(gone))
  assert("silo-public" not in gone.map(id => id.split(":").last()), message: repr(gone))
}
