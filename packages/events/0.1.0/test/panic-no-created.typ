// A note with no `created` has no JSCalendar `updated`: the converter panics naming it.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": idea, ideas, rookery
#show: rookery
#event("undated", datetime(year: 2027, month: 3, day: 4, hour: 9, minute: 0, second: 0))[Body.]
#context event-to-jscalendar(ideas(values: true).at(0))
