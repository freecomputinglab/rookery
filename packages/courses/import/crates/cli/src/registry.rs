use std::sync::Arc;

use rookery_courses_catalog::CatalogSource;
use rookery_courses_registrar::{MockRegistrar, Registry, SchoolId};

/// The single place a school is registered. The mock is added only on request.
pub fn build(include_mock: bool) -> Registry {
    let mut registry = Registry::new();
    registry.register(Arc::new(rookery_courses_nyu::registrar()));
    if include_mock {
        registry.register(Arc::new(MockRegistrar::sample()));
    }
    registry
}

/// The catalog source of `school`, for the schools that have one.
pub fn catalog(school: &SchoolId) -> Option<CatalogSource> {
    match school.0.as_str() {
        "nyu" => Some(CatalogSource::new(rookery_courses_nyu::catalog_config())),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ids(r: &Registry) -> Vec<String> {
        let mut ids: Vec<String> = r.schools().into_iter().map(|s| s.id.0).collect();
        ids.sort();
        ids
    }

    #[test]
    fn nyu_always_mock_only_when_asked() {
        assert_eq!(ids(&build(false)), ["nyu"]);
        assert_eq!(ids(&build(true)), ["mock", "nyu"]);
    }

    #[test]
    fn only_nyu_has_a_catalog() {
        assert!(catalog(&SchoolId::from("nyu")).is_some());
        assert!(catalog(&SchoolId::from("mock")).is_none());
    }
}
