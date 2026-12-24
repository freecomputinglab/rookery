//! Live-network tests against NYU's class search; run with `just live`.

use rookery_courses_fose::{FoseConfig, FoseRegistrar};
use rookery_courses_registrar::{CourseSummary, Registrar, School, SchoolId};

#[tokio::test]
#[ignore = "live network"]
async fn details_fetches_meetings_without_a_prior_search() {
    let registrar = FoseRegistrar::new(FoseConfig {
        school: School {
            id: SchoolId::from("nyu"),
            name: "New York University".into(),
        },
        base_url: "https://bulletins.nyu.edu/class-search/".into(),
        skip_term_codes: vec![],
    });
    let course = CourseSummary {
        school: SchoolId::from("nyu"),
        term: "1268".into(),
        key: "crn:2912".into(),
        code: "ECON-UB 2".into(),
        title: "Any".into(),
        section: None,
        instructors: vec![],
        meets: None,
        start_date: None,
        end_date: None,
    };
    let detail = registrar.details(&course).await.expect("details");
    assert!(!detail.meetings.is_empty());
}
