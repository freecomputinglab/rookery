#import "/src/table.typ": _deps-order

#let row(name, descends: ()) = (name: name, descends: descends, closed: false, tags-dict: (:), priority: 0)
#_deps-order((row("c", descends: ("d",)), row("d", descends: ("c",))))
