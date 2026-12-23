use std::sync::Arc;

use crate::error::Result;
use crate::model::{CourseDetail, CourseSummary, Query, School, SchoolId, Term};

/// Whether a registrar's robots.txt permits automated bulk access to its API.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum BulkAccess {
    Allowed,
    /// `rule` is the matching robots.txt line, e.g. `Disallow: /class-search/api`.
    Disallowed {
        rule: String,
    },
    /// Could not be determined; never treat as permission.
    Unknown {
        reason: String,
    },
}

/// One school's course catalog. Implement this in a new crate to add a school.
#[async_trait::async_trait]
pub trait Registrar: Send + Sync {
    fn school(&self) -> School;
    /// Available terms, newest first.
    async fn terms(&self) -> Result<Vec<Term>>;
    async fn search(&self, query: &Query) -> Result<Vec<CourseSummary>>;
    async fn details(&self, course: &CourseSummary) -> Result<CourseDetail>;
    /// Whether the registrar's robots.txt permits bulk automated access to its API.
    /// Adapters that cannot check keep this default.
    async fn bulk_access(&self) -> BulkAccess {
        BulkAccess::Unknown {
            reason: "this registrar does not check robots.txt".into(),
        }
    }
}

/// The set of registrars the app knows about, in registration order.
#[derive(Clone, Default)]
pub struct Registry {
    registrars: Vec<Arc<dyn Registrar>>,
}

impl std::fmt::Debug for Registry {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Registry")
            .field(
                "schools",
                &self
                    .registrars
                    .iter()
                    .map(|r| r.school().id)
                    .collect::<Vec<_>>(),
            )
            .finish()
    }
}

impl Registry {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn register(&mut self, r: Arc<dyn Registrar>) {
        self.registrars.push(r);
    }

    pub fn get(&self, id: &SchoolId) -> Option<Arc<dyn Registrar>> {
        self.registrars
            .iter()
            .find(|r| &r.school().id == id)
            .cloned()
    }

    /// Schools in registration order.
    pub fn schools(&self) -> Vec<School> {
        self.registrars.iter().map(|r| r.school()).collect()
    }

    pub fn all(&self) -> Vec<Arc<dyn Registrar>> {
        self.registrars.clone()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::mock::MockRegistrar;

    #[test]
    fn debug_lists_registered_school_ids() {
        let mut registry = Registry::new();
        registry.register(Arc::new(MockRegistrar::sample()));
        let shown = format!("{:?}", registry);
        assert!(shown.contains("mock"), "got: {shown}");
    }
}
