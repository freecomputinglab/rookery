use chrono::{NaiveDate, TimeZone, Utc};
use rookery_courses_record::{CourseFile, Store};
use rookery_courses_registrar::{CourseDetail, CourseSummary, Meeting, SchoolId};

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
fn a_fresh_import_replaces_registrar_tags_and_clears_what_it_stops_sending() {
    let dir = std::env::temp_dir().join(format!("dates-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let store = Store::new(&dir);
    let mut first = summary(day(2026, 9, 2), day(2026, 12, 14));
    first.instructors = vec!["Ada Lovelace".into()];
    let path = store
        .save(CourseFile::from_summary(&first, Some("Fall 2026"), now()))
        .unwrap();
    let mut hand = store.load(&path).unwrap();
    hand.tags.insert("my-note".into(), None);
    std::fs::write(&path, serde_json::to_string(&hand).unwrap()).unwrap();

    store
        .save(CourseFile::from_summary(&summary(None, None), None, now()))
        .unwrap();
    let cleared = store.load(&path).unwrap();
    assert_eq!(cleared.start_date(), None);
    assert_eq!(cleared.end_date(), None);
    assert!(cleared.instructors().is_empty());
    assert_eq!(cleared.term_label(), Some("Fall 2026"));
    assert!(cleared.tags.contains_key("my-note"));
    assert!(cleared.tags.contains_key("term-1268"));

    let mut empty = summary(day(2026, 9, 9), None);
    empty.section = Some(String::new());
    store
        .save(CourseFile::from_summary(&empty, None, now()))
        .unwrap();
    let moved = store.load(&path).unwrap();
    assert_eq!(moved.start_date(), day(2026, 9, 9));
    assert_eq!(moved.section(), None);
    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn a_detailed_refresh_clears_meetings_and_description_but_a_summary_keeps_them() {
    let dir = std::env::temp_dir().join(format!("dates-detail-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let store = Store::new(&dir);
    let full = CourseDetail {
        summary: summary(day(2026, 9, 2), day(2026, 12, 14)),
        description: Some("Consumer theory.".into()),
        meetings: vec![Meeting {
            weekday: chrono::Weekday::Tue,
            start: chrono::NaiveTime::from_hms_opt(9, 30, 0).unwrap(),
            end: chrono::NaiveTime::from_hms_opt(10, 45, 0).unwrap(),
            location: None,
        }],
        url: None,
        extra: Default::default(),
    };
    let path = store
        .save(CourseFile::from_detail(&full, None, now()))
        .unwrap();
    assert_eq!(store.load(&path).unwrap().data.meetings.len(), 1);

    store
        .save(CourseFile::from_summary(
            &summary(day(2026, 9, 2), None),
            None,
            now(),
        ))
        .unwrap();
    let kept = store.load(&path).unwrap();
    assert_eq!(kept.data.meetings.len(), 1);
    assert_eq!(kept.data.description.as_deref(), Some("Consumer theory."));

    let bare = CourseDetail {
        description: None,
        meetings: vec![],
        ..full
    };
    store
        .save(CourseFile::from_detail(&bare, None, now()))
        .unwrap();
    let cleared = store.load(&path).unwrap();
    assert!(cleared.data.meetings.is_empty());
    assert_eq!(cleared.data.description, None);
    let _ = std::fs::remove_dir_all(&dir);
}
