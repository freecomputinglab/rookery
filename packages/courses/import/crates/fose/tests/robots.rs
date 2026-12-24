use rookery_courses_fose::robots::evaluate;
use rookery_courses_registrar::BulkAccess::{self, Allowed, Disallowed};

const NYU: &str = include_str!("fixtures/nyu-robots.txt");

fn disallowed(rule: &str) -> BulkAccess {
    Disallowed { rule: rule.into() }
}

#[test]
fn nyu_disallows_class_search_api() {
    match evaluate(NYU, "rookery-courses-import", "/class-search/api/") {
        Disallowed { rule } => assert!(rule.starts_with("Disallow: /class-search/api"), "{rule}"),
        other => panic!("{other:?}"),
    }
}

#[test]
fn nyu_allows_course_pages() {
    assert_eq!(
        evaluate(NYU, "rookery-courses-import", "/courses/mcc_ue/"),
        Allowed
    );
}

#[test]
fn named_group_overrides_star() {
    let t = "User-agent: *\nDisallow: /\n\nUser-agent: Rookery-Courses-Import\nAllow: /\n";
    assert_eq!(evaluate(t, "rookery-courses-import", "/x"), Allowed);
    assert_eq!(evaluate(t, "other", "/x"), disallowed("Disallow: /"));
}

#[test]
fn allow_wins_tie() {
    let t = "User-agent: *\nDisallow: /a\nAllow: /a\n";
    assert_eq!(evaluate(t, "rookery-courses-import", "/a/b"), Allowed);
}

#[test]
fn longest_match_wins() {
    let t = "User-agent: *\nDisallow: /a/\nAllow: /a/b\n";
    assert_eq!(evaluate(t, "rookery-courses-import", "/a/b/c"), Allowed);
    assert_eq!(
        evaluate(t, "rookery-courses-import", "/a/c"),
        disallowed("Disallow: /a/")
    );
}

#[test]
fn empty_disallow_allows_all() {
    assert_eq!(
        evaluate("User-agent: *\nDisallow:\n", "rookery-courses-import", "/x"),
        Allowed
    );
}

#[test]
fn wildcards_and_end_anchor() {
    let t = "User-agent: *\nDisallow: /*.json$\nDisallow: /p*/tmp\n";
    assert_eq!(
        evaluate(t, "rookery-courses-import", "/a/b.json"),
        disallowed("Disallow: /*.json$")
    );
    assert_eq!(
        evaluate(t, "rookery-courses-import", "/a/b.json?x=1"),
        Allowed
    );
    assert_eq!(
        evaluate(t, "rookery-courses-import", "/pub/tmp/x"),
        disallowed("Disallow: /p*/tmp")
    );
    assert_eq!(evaluate(t, "rookery-courses-import", "/q/tmp"), Allowed);
}

#[test]
fn empty_file_allows() {
    assert_eq!(evaluate("", "rookery-courses-import", "/x"), Allowed);
}
