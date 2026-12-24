---
id: rookery-meeting-feed-titles-name-the-48426176
short-id: '4842'
title: Meeting feed titles name the participants
created-at: 2026-12-24T12:38:40+01:00
priority: 1
labels:
- austringer
deps:
- blocked-by:rookery-events-readme-documents-the-jscalendar-b9c96dc6
closed: true
closed-at: 2026-12-24T12:40:54+01:00
---
In the example site's built feed `example/build/html/tags/meeting.xml` (after `cd example && rheo compile . --html`), meeting item titles read "Meeting with , on 12.5.26": the derived title in `events/0.1.0/src/meeting.typ` uses `ref`s to participants, which render empty in the feed's plain-text projection, while `ideas()` labels resolve.

Touches: events/0.1.0/src/meeting.typ, events/0.1.0/test/

1. Reproduce: compile the example and grep the feed for "Meeting with ,".
2. Build the derived title as plain text from the participants' titles/names (look them up as `event-to-jscalendar` in `src/standard.typ` does for participant names), so feed and page agree; keep the page's linked rendering if it is separate from the title string.
3. Add a test asserting a derived title contains a participant's title.

VERIFY: `cd events/0.1.0 && just test` passes; the rebuilt example feed has no "Meeting with ,"; `bd status <id>`.