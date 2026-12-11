// The cycle check is a pure walk over the final registry (run at bundle root
// by `.marrow.typ`), so it is driven directly here.
#import "/src/lib.typ": _assert-no-descends-cycle
#_assert-no-descends-cycle((
  "idea:a": (descends: ("idea:b",)),
  "idea:b": (descends: ("idea:a", "idea:missing")),
))
