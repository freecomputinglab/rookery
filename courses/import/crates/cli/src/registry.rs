use std::sync::Arc;

use rookery_courses_registrar::{MockRegistrar, Registry};

/// The single place a school is registered. The mock is added only on request.
pub fn build(include_mock: bool) -> Registry {
    let mut registry = Registry::new();
    registry.register(Arc::new(rookery_courses_nyu::registrar()));
    if include_mock {
        registry.register(Arc::new(MockRegistrar::sample()));
    }
    registry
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
}
