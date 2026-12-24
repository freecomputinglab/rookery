use chrono::{NaiveDate, TimeZone, Utc};
use rookery_courses_record::{CourseFile, Store};
use rookery_courses_registrar::{CourseSummary, SchoolId};

fn summary(start: Option<NaiveDate>, end: Option<NaiveDate>) -> CourseSummary {
    CourseSummary {
        school: SchoolId::from("nyu"),
        term: "1268".into(),
        key: "crn:2912".into(),
        code: "ECON-UB 2".into(),
        title: "Microeconomics with Calculus".into(),
        section: Some("001".into()),
        instructors: vec![],
        meets: None,
        start_date: start,
        end_date: end,
    }
}

fn day(y: i32, m: u32, d: u32) -> Option<NaiveDate> {
    NaiveDate::from_ymd_opt(y, m, d)
}

fn now() -> chrono::DateTime<Utc> {
    Utc.with_ymd_and_hms(2026, 8, 1, 0, 0, 0).unwrap()
}

#[test]
fn section_dates_are_tags_and_round_trip() {
    let file = CourseFile::from_summary(&summary(day(2026, 9, 2), day(2026, 12, 14)), None, now());
    let json = serde_json::to_value(&file).unwrap();
    assert_eq!(json["tags"]["course-start"], "2026-09-02");
    assert_eq!(json["tags"]["course-end"], "2026-12-14");
    assert!(json["data"].get("startDate").is_none());
    assert!(json["data"].get("endDate").is_none());

    let back: CourseFile = serde_json::from_value(json).unwrap();
    assert_eq!(back.start_date(), day(2026, 9, 2));
    assert_eq!(back.end_date(), day(2026, 12, 14));
}

#[test]
fn a_malformed_date_tag_reads_as_none() {
    let mut file = CourseFile::from_summary(&summary(None, None), None, now());
    file.set_str("course-start", Some("soon"));
    assert_eq!(file.start_date(), None);
}

#[test]
fn a_fresh_import_replaces_dates_and_missing_ones_keep_the_old() {
    let dir = std::env::temp_dir().join(format!("dates-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let store = Store::new(&dir);
    let path = store
        .save(CourseFile::from_summary(
            &summary(day(2026, 9, 2), day(2026, 12, 14)),
            None,
            now(),
        ))
        .unwrap();

    store
        .save(CourseFile::from_summary(&summary(None, None), None, now()))
        .unwrap();
    let kept = store.load(&path).unwrap();
    assert_eq!(kept.start_date(), day(2026, 9, 2));
    assert_eq!(kept.end_date(), day(2026, 12, 14));

    store
        .save(CourseFile::from_summary(
            &summary(day(2026, 9, 9), day(2026, 12, 21)),
            None,
            now(),
        ))
        .unwrap();
    let moved = store.load(&path).unwrap();
    assert_eq!(moved.start_date(), day(2026, 9, 9));
    assert_eq!(moved.end_date(), day(2026, 12, 21));
    let _ = std::fs::remove_dir_all(&dir);
}
