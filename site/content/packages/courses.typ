#set document(
  title: "Rookery - @rookery/courses",
  date: datetime(year: 2026, month: 12, day: 23),
)

#idea(<rookery-courses>, tag: "package", title: [`@rookery/courses`])[
  Models one university course section as a note.
  The record is a JSON file checked against a schema, so a registrar importer can refresh its fields without touching the prose you wrote beside it.

  ```typ
  #import "@rookery/core:0.2.1": rookery
  #import "@rookery/courses:0.1.0": course, courses-table
  #show: rookery

  #course(json("courses/nyu/1268/econ-ub-2-001.json"))[Owner's notes.]

  #context courses-table(school: "nyu")
  ```

  The course note carries the flat tags `course`, `school-<school>` and `term-<termCode>`, which core's syndication publishes as Atom categories, so `course-sections()` and `course-filter(..)` can advertise a feed per school and term.
]
