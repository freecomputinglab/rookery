---
id: rookery-decide-event-open-questions-b920b181
short-id: b92
title: Decide event open questions
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-events
- human
deps: []
closed: false
---
Two questions block parts of the events work (birds labelled `feat-events`), and both are design calls rather than implementation.

## Decide

1. **The zone of a timeline deadline.** A call's deadline is often Anywhere-on-Earth (`Etc/GMT+12`) while its event is in Lisbon. A timeline entry can carry a free `zone` key, but `deadline:` writes a bare date. Option A: `cfps` takes `deadline-zone:` and writes the entry in its dictionary form (local to cfps). Option B: timeline grows a zone argument for every family (right if todos want it too).
2. **`#meeting` as an event.** A meeting is a pinpoint with participants, and its `occurred` log entry stands in for an occurrence. Moving `#meeting` onto `timed(idea)` would make it kind `event` and give it the full JSCalendar Event, which would replace the narrower `meeting-to-jscalendar` converter. Decide whether to do it, and whether `occurred` then goes away.

## Method and context

- Record each decision as a bird (or as an edit to the affected one) once made. This bird exists so the questions aren't lost in a design document.