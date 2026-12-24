use rookery_courses_catalog::{parse, should_fetch};
use rookery_courses_fose::robots;
use rookery_courses_registrar::BulkAccess;

const PAGE: &str = include_str!("fixtures/nyu-mcc_ue.html");
const SITEMAP: &str = include_str!("fixtures/nyu-sitemap.xml");
const ROBOTS: &str = include_str!("../../fose/tests/fixtures/nyu-robots.txt");
const URL: &str = "https://bulletins.nyu.edu/courses/mcc_ue/";

#[test]
fn parses_the_mcc_ue_page() {
    let courses = parse::parse_subject_page(PAGE, URL).unwrap();
    assert_eq!(courses.len(), 139);
    let first = courses.iter().find(|c| c.code == "MCC-UE 1").unwrap();
    assert_eq!(first.title, "Introduction to Media Studies");
    let d = first.description.as_deref().unwrap();
    assert!(d.starts_with("This course introduces"));
    assert!(!d.contains('<') && !d.contains('\u{a0}'));
    assert_eq!(first.url, URL);
}

#[test]
fn sitemap_has_the_subject_lastmod() {
    assert_eq!(
        parse::sitemap_lastmod(SITEMAP, URL).as_deref(),
        Some("2026-05-08")
    );
    assert_eq!(parse::sitemap_lastmod(SITEMAP, "https://x/nope/"), None);
}

fn sitemap(entries: &str) -> String {
    format!("<urlset>{entries}</urlset>")
}

#[test]
fn sitemap_skips_an_entry_without_loc() {
    let xml = sitemap(&format!(
        "<url><lastmod>2020-01-01</lastmod></url><url><loc>{URL}</loc><lastmod>2026-05-08</lastmod></url>"
    ));
    assert_eq!(
        parse::sitemap_lastmod(&xml, URL).as_deref(),
        Some("2026-05-08")
    );
}

#[test]
fn sitemap_ignores_a_trailing_slash_difference() {
    let xml = sitemap(
        "<url><loc>https://bulletins.nyu.edu/courses/mcc_ue</loc><lastmod>2026-05-08</lastmod></url>",
    );
    assert_eq!(
        parse::sitemap_lastmod(&xml, URL).as_deref(),
        Some("2026-05-08")
    );
}

#[test]
fn sitemap_ignores_a_scheme_difference() {
    let xml = sitemap(
        "<url><loc>http://Bulletins.NYU.edu/courses/mcc_ue/</loc><lastmod>2026-05-08</lastmod></url>",
    );
    assert_eq!(
        parse::sitemap_lastmod(&xml, URL).as_deref(),
        Some("2026-05-08")
    );
}

#[test]
fn robots_allows_catalog_but_not_class_search_api() {
    assert_eq!(
        robots::evaluate(ROBOTS, "rookery-courses-import", "/courses/mcc_ue/"),
        BulkAccess::Allowed
    );
    assert!(matches!(
        robots::evaluate(ROBOTS, "rookery-courses-import", "/class-search/api/"),
        BulkAccess::Disallowed { .. }
    ));
}

#[test]
fn lastmod_skip_decision() {
    assert!(!should_fetch(Some("a"), Some("a"), false));
    assert!(should_fetch(Some("a"), Some("b"), false));
    assert!(should_fetch(None, Some("b"), false));
    assert!(should_fetch(Some("a"), Some("a"), true));
    assert!(should_fetch(Some("a"), None, false));
}
