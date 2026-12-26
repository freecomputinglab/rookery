#import "/src/lib.typ": *
#let schema = ("$id": "https://example.org/k/schema.json", "$defs": (thing: (:)), "x-rookery": (kinds: (thing: (tag: "thing"))))
#kind(schema, "missing")
