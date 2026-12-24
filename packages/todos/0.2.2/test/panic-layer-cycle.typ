#import "/src/lib.typ": todo-graph, layer-of

#let row(name, descends: ()) = (name: name, descends: descends, closed: false, tags-dict: (:))
#layer-of(todo-graph(rows: (row("c", descends: ("d",)), row("d", descends: ("c",)))))
