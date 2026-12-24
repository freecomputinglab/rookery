---
id: rookery-importer-records-section-start-and-end-16451f33
short-id: '164'
title: Importer records section start and end dates
created-at: 2026-12-24T09:58:29+01:00
priority: 2
labels:
- feat-events
deps:
- blocked-by:rookery-courses-adopt-the-kind-contract-d8c86740
- blocked-by:rookery-courses-unpack-record-into-tags-09100a4a
- blocked-by:rookery-importer-finds-a-course-by-registrar-key-f5492645
closed: true
closed-at: 2026-12-24T10:55:27+01:00
---
## Goal

The course importer drops each section's first and last day of instruction, although the registrar sends them. FOSE search results (NYU) carry `start_date` and `end_date` on every result, e.g. CRN 2912 (ECON-UB 2, section 001, term 1268) has `"start_date":"2026-09-02","end_date":"2026-12-14"`. Without them a course's weekly meeting slots cannot be anchored to real dates, so its JSCalendar export (the bird "Courses on events") cannot turn them into calendar events. Carry the two dates from the FOSE search result through `CourseSummary` into the course record as `startDate` and `endDate`.

All paths are relative to the project root. The importer is the Rust workspace `courses/import/`. Run its commands from that directory.

## Decisions already made — do not re-derive

- Names: `start_date`/`end_date` in Rust on `CourseSummary`. In the course FILE they are TAGS, `course-start` and `course-end`, valued `YYYY-MM-DD` strings, because a course's scalar facts live in `course-*` tags and nothing scalar is added to `data` (the bird "Courses keep their scalar facts in tags" moved the others there and added tag accessors on `CourseFile`). Type `Option<chrono::NaiveDate>` in Rust.
- An empty or malformed date in the FOSE response becomes `None`. It is never a parse error, because a bad date must not fail a whole scrape.
- These are registrar-owned fields: a fresh import replaces them, exactly as it replaces `courseCode`.

## Locate

- `rg -n 'pub struct CourseSummary' courses/import/crates` gives one hit, `crates/registrar/src/model.rs` (~line 46). Its last field is `pub meets: Option<String>,`.
- `rg -n 'struct SearchResult' courses/import/crates` gives one hit, `crates/fose/src/parse.rs` (~line 32), a serde struct whose fields are all `#[serde(default)] String`. The last is `srcdb`.
- `rg -n 'summaries.push\(CourseSummary' courses/import/crates` gives one hit in `crates/fose/src/parse.rs` (~line 97), inside the search-parsing function. It sets `meets: non_empty(&r.meets),` last.
- `rg -n 'CourseSummary \{' courses/import` lists every other constructor that must gain the two fields: `crates/registrar/src/mock.rs`, `crates/fose/tests/live.rs`, and `crates/scrape/tests/scrape.rs` (inside `fn summary(code: &str, section: &str)`). The struct definition is also a hit; skip it.
- `rg -n 'pub struct CourseRecord' courses/import/crates` gives one hit in `crates/record/src/file.rs` (~line 33). Field `pub updated_at: Option<DateTime<Utc>>,` sits in it, with `#[serde(default, skip_serializing_if = "Option::is_none")]` above.
- `rg -n 'pub fn from_summary' courses/import/crates` gives one hit in `file.rs` (~line 158). It builds `data: CourseRecord { .. }` with `term_label: term_label.map(str::to_owned),`.
- `rg -n 'fn merge_from_registrar' courses/import/crates` gives one hit in `file.rs` (~line 228). It copies fresh fields with `if f.course_code.as_deref().is_some_and(..)`.
- Schema: `$defs/course` in `courses/0.1.0/schema.json` constrains the course's tags (`rg -n '"course-school"' courses/0.1.0/schema.json`); `$defs/date` has the pattern `^\d{4}-\d{2}-\d{2}$`. Tag accessors and setters on `CourseFile` are in `crates/record/src/file.rs` (`rg -n 'fn course_code\(|fn set_withdrawn_at' courses/import/crates/record/src/file.rs`). If either is missing, stop and report: this bird depends on that one.
- Tests: `crates/fose/tests/parse.rs` has `fn search_parses_econ_ub_2_section_001()`, which looks up `crn:2912` in the `SEARCH` fixture. `crates/record/tests/record.rs` holds the record tests.

## Steps

1. In `CourseSummary`, after `meets`, add `pub start_date: Option<chrono::NaiveDate>,` and `pub end_date: Option<chrono::NaiveDate>,`, with one doc comment: "First and last day the section meets, when the registrar publishes them."
2. In every other `CourseSummary { .. }` constructor found above, add `start_date: None, end_date: None,`.
3. In `SearchResult`, add `#[serde(default)] start_date: String,` and `#[serde(default)] end_date: String,`. In the `summaries.push(CourseSummary {` literal, set each to `non_empty(&r.start_date).and_then(|s| chrono::NaiveDate::parse_from_str(&s, "%Y-%m-%d").ok())` (and the same for `end_date`). Adjust if `non_empty` returns `&str` rather than `String`. Check its signature in the same file.
4. On `CourseFile`, add `start_date()`/`end_date()` accessors and setters for the `course-start`/`course-end` tags, in the style of the existing tag accessors (a malformed tag value reads as `None`). Set them in `from_summary` from `s.start_date` and `s.end_date`. In `merge_from_registrar`, replace each when the fresh value is `Some`.
5. In `$defs/course`'s `tags.properties` of `courses/0.1.0/schema.json`, add `"course-start"` and `"course-end"`, each `{ "$ref": "#/$defs/date", "description": "First (last) day the section meets." }`, not required.
6. Tests: in `search_parses_econ_ub_2_section_001`, assert `s.start_date == NaiveDate::from_ymd_opt(2026, 9, 2)` and `s.end_date == NaiveDate::from_ymd_opt(2026, 12, 14)`. In `crates/record/tests/record.rs`, add a test that a record built from a summary with both dates serializes the tag `"course-start":"2026-09-02"` (and nothing new in `data`) and round-trips, and that merging a fresh file with `None` dates keeps the old ones.

## Non-goals

- Do not touch `courses/0.1.0/src/` or any Typst file. Using the dates is the bird "Courses on events".
- Do not add term-level dates or change the store's paths or file names.
- Do not edit the fixtures.

## Touches

Touches: courses/import/crates/registrar/src/model.rs, courses/import/crates/registrar/src/mock.rs, courses/import/crates/fose/src/parse.rs, courses/import/crates/fose/tests/parse.rs, courses/import/crates/fose/tests/live.rs, courses/import/crates/scrape/tests/scrape.rs, courses/import/crates/record/src/file.rs, courses/import/crates/record/tests/record.rs, courses/0.1.0/schema.json

## Verify

- `cd courses/import && just check` passes (fmt, clippy with `-D warnings`, all tests).
- `cd courses/0.1.0 && just test` still passes.
- The schema check that the bird "Validate every schema.json" adds (`just validate-schemas` at the root) passes. If that recipe does not exist yet, `cd courses/0.1.0 && just validate-schema` passes instead.