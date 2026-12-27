// The one place this project names a rookery version. Import order matters: a
// later star-import shadows an earlier one, so `timeline`'s dated `idea`
// replaces core's.
#import "@rookery/core:0.2.2": *
#import "@rookery/timeline:0.2.2": *
#import "@rookery/bibtex:0.2.2": bibtex, CITATION-KIND
#import "@rookery/events:0.1.1": meetings, EVENT-KIND
#import "@rookery/courses:0.1.1": course, courses-table, course-sections, course-filter, course-updated, COURSE-KIND
