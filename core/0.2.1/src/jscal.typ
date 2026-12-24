// rookery — JSCalendar (RFC 8984) date formatting, shared by every kind's
// converter. Pure: imports nothing from core.
//
// A Typst datetime has no zone, so `jscal-local` yields a `LocalDateTime` and
// `jscal-utc` appends `Z` for a time the caller knows is UTC.

#let _FMT = "[year]-[month]-[day]T[hour]:[minute]:[second]"

#let jscal-local(dt) = {
  let date-only = dt.hour() == none
  let d = if date-only {
    datetime(year: dt.year(), month: dt.month(), day: dt.day(), hour: 0, minute: 0, second: 0)
  } else { dt }
  (value: d.display(_FMT), date-only: date-only)
}

#let jscal-utc(dt) = jscal-local(dt).value + "Z"

// A rookery zone as JSCalendar's `timeZone`: `AoE` has no IANA name, so it is
// the fixed offset UTC-12; any other zone is already an IANA identifier.
#let jscal-zone(z) = if z == none { none } else if z == "AoE" { "Etc/GMT+12" } else { z }
