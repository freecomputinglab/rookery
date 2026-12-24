// Counterpart of `slugify` in `courses/import/crates/record/src/store.rs`:
// lowercase, each run of non-alphanumerics becomes one `-`, ends trimmed. The
// importer and `#course` must spell `school-*` and `term-*` tags identically.

#let _slug(s) = lower(s).replace(regex("[^\p{Alphabetic}\p{N}]+"), "-").trim("-")
