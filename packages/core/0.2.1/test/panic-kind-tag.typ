#import "/src/lib.typ": *
#show: rookery
#let schema = ("$id": "https://example.org/k/schema.json", "$defs": (thing: (:)), "x-rookery": (kinds: (thing: (tag: "thing"))))
#idea(<idea-kind-tag>, title: [No tag], kind: kind(schema, "thing"))
