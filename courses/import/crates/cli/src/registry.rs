use std::sync::Arc;

use rookery_courses_registrar::{MockRegistrar, Registry};

/// The single place a school is registered.
pub fn build(include_mock: bool) -> Registry {
    let mut registry = Registry::new();
    if include_mock {
        registry.register(Arc::new(MockRegistrar::sample()));
    }
    registry
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mock_only_when_asked() {
        assert!(build(false).schools().is_empty());
        assert_eq!(build(true).schools().len(), 1);
    }
}
