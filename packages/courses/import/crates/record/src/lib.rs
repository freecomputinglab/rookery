//! Course records as `@rookery/courses` JSON files: one idea-shaped file per course section,
//! its scalar facts as `course-*` tags and the registrar's nested
//! material under `data`. `courses/0.1.0/schema.json` describes
//! what these types write.

mod file;
mod store;

pub use file::{
    Assignment, CourseFile, CourseRecord, KIND_URI, Meeting, Reading, SCHEMA_URI, SCHEMA_VERSION,
    TAG_CODE, TAG_END, TAG_INSTRUCTORS, TAG_REGISTRAR_KEY, TAG_SCHOOL, TAG_SECTION, TAG_START,
    TAG_TERM, TAG_TERM_LABEL, TAG_URL, TAG_WITHDRAWN, Week, Weekday,
};
pub use store::{Store, StoreError, path_component, slugify, term_dir_name};
