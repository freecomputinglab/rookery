// Rendered fixture for `test/check.sh`: the markup of a full course, a
// withdrawn one, and a sparse one.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": rookery

#show: rookery

#let sample = json("/test/fixtures/sample.json")

#course(sample)[Owner's notes.]
#course((..sample, name: "withdrawn-one", data: (..sample.data, withdrawnAt: "2026-11-01T00:00:00Z")))
#course((name: "sparse", data: (schemaVersion: 1, school: "nyu", name: "Sparse")))

#context courses-table()
