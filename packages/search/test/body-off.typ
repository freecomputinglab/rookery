// Unit fixture for the build-wide body switch, `_body-off` in `/src/lib.typ`.
//
// Run with `just test` from `search/0.2.3`, which compiles this with
// `--input rookery-search-body=off`; `assert.eq` fails the compile with a line
// number, same shape as `test/units.typ`.
//
// `--features html` is mandatory even though nothing here renders HTML —
// `std.target` is gated by the feature, and `/src/lib.typ` reads it at
// import time.

#import "/src/lib.typ": _body-off

#assert.eq(_body-off(), true)
