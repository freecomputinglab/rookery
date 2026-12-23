//! School-agnostic domain model and the [`Registrar`] trait every school adapter implements.

pub mod error;
pub mod mock;
pub mod model;
pub mod registrar;

pub use error::{RegistrarError, Result};
pub use mock::MockRegistrar;
pub use model::{CourseDetail, CourseSummary, Meeting, Query, School, SchoolId, Term};
pub use registrar::{BulkAccess, Registrar, Registry};

/// User-Agent every HTTP adapter must send.
pub const USER_AGENT: &str = concat!(
    "rookery-courses-import/",
    env!("CARGO_PKG_VERSION"),
    " (course importer)"
);
