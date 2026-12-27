// Two course sections minted from JSON records. A section's weekly readings
// name keys from `references.bib`; the owner's prose follows the record and
// links the reading notes.
#set document(title: "Sections")

= Sections

#course(json("courses/econ-2-001.json"))[
  Start with @mankiw2019macro; week two argues against it from
  @blanchard1989lessons.
]

#course(json("courses/hist-ua-10-001.json"))[
  @thompson1991customs frames the first week, and @hartwell2019soil is the
  background on soil.
]
