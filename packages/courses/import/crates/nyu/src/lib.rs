//! NYU, via its CourseLeaf class search (`bulletins.nyu.edu/class-search`).

use rookery_courses_catalog::CatalogConfig;
use rookery_courses_fose::{FoseConfig, FoseRegistrar};
use rookery_courses_registrar::{School, SchoolId};

/// NYU's class search. Still labelled beta by NYU, so the URL lives only here.
pub const BASE_URL: &str = "https://bulletins.nyu.edu/class-search/";

pub fn config() -> FoseConfig {
    FoseConfig {
        school: School {
            id: SchoolId::from("nyu"),
            name: "New York University".to_owned(),
        },
        base_url: BASE_URL.to_owned(),
        // NYU's term picker lists the current main term under the combined code `9999`
        // (e.g. "Fall 2026", spanning 1268, 1268GLOB, 1268NC, 1268SH); it is a real,
        // searchable term, so nothing is skipped.
        skip_term_codes: vec![],
    }
}

/// NYU's course catalog (bulletins), read one subject page at a time.
pub fn catalog_config() -> CatalogConfig {
    CatalogConfig {
        school: config().school,
        base_url: "https://bulletins.nyu.edu/".to_owned(),
        subject_path: "courses/{subject}/".to_owned(),
        sitemap_path: "sitemap.xml".to_owned(),
    }
}

pub fn registrar() -> FoseRegistrar {
    FoseRegistrar::new(config())
}

#[cfg(test)]
mod tests {
    #[test]
    fn catalog_subject_url() {
        let source = rookery_courses_catalog::CatalogSource::new(super::catalog_config());
        assert_eq!(
            source.subject_url("mcc_ue"),
            "https://bulletins.nyu.edu/courses/mcc_ue/"
        );
    }

    use rookery_courses_registrar::{BulkAccess, Query, Registrar};

    use super::*;

    #[tokio::test]
    #[ignore = "network: fetches bulletins.nyu.edu/robots.txt only"]
    async fn live_bulk_access_is_disallowed() {
        let access = registrar().bulk_access().await;
        assert!(
            matches!(access, BulkAccess::Disallowed { .. }),
            "{access:?}"
        );
    }

    #[tokio::test]
    #[ignore = "network: hits bulletins.nyu.edu"]
    async fn live_terms_and_search() {
        let r = registrar();
        let terms = r.terms().await.expect("terms");
        assert!(!terms.is_empty());
        let hits = r
            .search(&Query {
                term: terms[0].code.clone(),
                keyword: Some("calculus".to_owned()),
                subject: None,
            })
            .await
            .expect("search");
        assert!(!hits.is_empty());
        r.details(&hits[0]).await.expect("details");
    }
}
