// The one place this project names a rookery version. Import order matters: a
// later star-import shadows an earlier one, so `timeline`'s dated `idea` and
// `todos`' skinned `window` replace core's.
#import "@rookery/core:0.2.1": *
#import "@rookery/search:0.2.2": *
#import "@rookery/timeline:0.2.1": *
#import "@rookery/todos:0.2.2": *
#import "@rookery/bibtex:0.2.1": bibtex
#import "@rookery/slipshow:0.2.2": slip, slipshow
#import "@rookery/meetings:0.2.1": meetings
#import "@rookery/pinboard:0.2.2": pinboard
#import "@rookery/cfps:0.2.2": cfps
#import "@rookery/courses:0.1.0": course, courses-table, course-sections, course-filter, course-updated, COURSE-KIND
