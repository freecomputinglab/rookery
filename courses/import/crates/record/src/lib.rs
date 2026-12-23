//! Course records as `@rookery/courses` JSON files: one idea-shaped file per course section,
//! the registrar's record under `data`. `courses/0.1.0/schema/course.schema.json` describes
//! what these types write.

mod file;
mod store;

pub use file::{
    Assignment, CourseFile, CourseRecord, Meeting, Reading, SCHEMA_URI, SCHEMA_VERSION, Week,
    Weekday,
};
pub use store::{Store, StoreError, path_component, slugify, term_dir_name};
