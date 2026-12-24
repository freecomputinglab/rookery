// Rendered fixture for `test/check.sh`: the markup of a full course, a
// withdrawn one, and a sparse one.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": rookery

#show: rookery

#let sample = json("/test/fixtures/sample.json")

#course(sample)[Owner's notes.]
#course((..sample, name: "withdrawn-one", tags: (..sample.tags, course-withdrawn: "2026-11-01T00:00:00Z")))
#course((name: "sparse", tags: (course-school: "nyu"), data: (schemaVersion: 2, name: "Sparse")))

#context courses-table()
