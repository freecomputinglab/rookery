//! Offline parser tests against responses recorded from NYU's class search on 2026-12-23.

use chrono::{NaiveTime, Weekday};
use rookery_courses_fose::parse::{
    meetings_key, parse_details, parse_search, parse_terms, strip_html,
};
use rookery_courses_registrar::{RegistrarError, SchoolId};

const SEARCH: &str = include_str!("fixtures/nyu-search-calculus.json");
const SEARCH_9999: &str = include_str!("fixtures/nyu-search-calculus-9999.json");
const DETAILS: &str = include_str!("fixtures/nyu-details-2912.json");
const PAGE: &str = include_str!("fixtures/nyu-class-search.html");

fn nyu() -> SchoolId {
    SchoolId::from("nyu")
}

#[test]
fn search_yields_one_summary_per_result() {
    let count = serde_json::from_str::<serde_json::Value>(SEARCH).unwrap()["count"]
        .as_u64()
        .unwrap() as usize;
    let (summaries, meetings) = parse_search(SEARCH, &nyu(), "1268").unwrap();
    assert_eq!(summaries.len(), count);
    assert!(summaries.iter().all(|s| s.key.starts_with("crn:")));
    assert!(
        summaries
            .iter()
            .all(|s| s.term == "1268" && s.school == nyu())
    );
    assert!(meetings.values().any(|m| !m.is_empty()));
    // NYU publishes no instructors.
    assert!(summaries.iter().all(|s| s.instructors.is_empty()));
}

#[test]
fn search_parses_econ_ub_2_section_001() {
    let (summaries, meetings) = parse_search(SEARCH, &nyu(), "1268").unwrap();
    let s = summaries.iter().find(|s| s.key == "crn:2912").unwrap();
    assert_eq!(s.code, "ECON-UB 2");
    assert_eq!(s.title, "Microeconomics with Calculus");
    assert_eq!(s.section.as_deref(), Some("001"));
    assert_eq!(s.meets.as_deref(), Some("TR 11a-12:15p"));
    assert_eq!(s.start_date, chrono::NaiveDate::from_ymd_opt(2026, 9, 2));
    assert_eq!(s.end_date, chrono::NaiveDate::from_ymd_opt(2026, 12, 14));

    // "TR" with meet_day 1 and 3: FOSE counts 0 = Monday.
    let m = &meetings[&meetings_key("1268", "crn:2912")];
    assert_eq!(m.len(), 2);
    assert_eq!(m[0].weekday, Weekday::Tue);
    assert_eq!(m[1].weekday, Weekday::Thu);
    assert_eq!(m[0].start, NaiveTime::from_hms_opt(11, 0, 0).unwrap());
    assert_eq!(m[0].end, NaiveTime::from_hms_opt(12, 15, 0).unwrap());
}

#[test]
fn search_handles_empty_meeting_times() {
    let json = r#"{"results":[
        {"crn":"1","code":"A 1","title":"t","no":"","meets":"","meetingTimes":"","instr":" Ada Smith , Grace Lin "},
        {"crn":"2","code":"A 2","title":"t","no":"","meets":"","meetingTimes":"[]","instr":""}
    ]}"#;
    let (summaries, meetings) = parse_search(json, &nyu(), "1268").unwrap();
    assert_eq!(summaries[0].instructors, ["Ada Smith", "Grace Lin"]);
    assert_eq!(summaries[0].section, None);
    assert_eq!(summaries[0].meets, None);
    assert!(meetings[&meetings_key("1268", "crn:1")].is_empty());
    assert!(meetings[&meetings_key("1268", "crn:2")].is_empty());
}

#[test]
fn details_are_plain_text() {
    let d = parse_details(DETAILS).unwrap();
    let desc = d.description.unwrap();
    assert!(!desc.is_empty());
    assert!(!desc.contains('<'));
    assert_eq!(d.extra["status"], "Active");
    assert_eq!(d.extra["credits"], "4 Hour Lecture");
    assert_eq!(d.extra["instructional_method"], "In-Person");
    assert_eq!(d.extra["campus_location"], "Washington Square");
    assert!(d.extra["notes"].starts_with("Pre-requisite:"));
    assert!(
        d.extra
            .values()
            .all(|v| !v.contains('<') && !v.contains('\n'))
    );
}

#[test]
fn topic_is_kept_when_present() {
    // The fixture's topic is empty, so it is dropped.
    assert!(!parse_details(DETAILS).unwrap().extra.contains_key("topic"));
    let d = parse_details(r#"{"topic":"<b>Data  Ethics</b>","hours_html":"3"}"#).unwrap();
    assert_eq!(d.extra["topic"], "Data Ethics");
    assert_eq!(d.extra["credits"], "3");
}

#[test]
fn fatal_is_a_parse_error() {
    assert!(matches!(
        parse_details(r#"{"fatal":"x"}"#),
        Err(RegistrarError::Parse(_))
    ));
    assert!(matches!(
        parse_search(r#"{"fatal":"x"}"#, &nyu(), "1268"),
        Err(RegistrarError::Parse(_))
    ));
}

#[test]
fn terms_come_from_the_term_picker() {
    let terms = parse_terms(PAGE, &[]).unwrap();
    assert!(terms.len() >= 3);
    assert_eq!(terms[0].code, "1274");
    assert_eq!(terms[0].label, "Spring 2027");
    // NYU lists its current main term under the combined code 9999.
    let fall = terms.iter().find(|t| t.code == "9999").unwrap();
    assert_eq!(fall.label, "Fall 2026");
    assert!(terms.iter().all(|t| t.label == t.label.trim()));
}

#[test]
fn terms_skip_configured_codes() {
    let terms = parse_terms(PAGE, &["9999".to_owned()]).unwrap();
    assert!(terms.len() >= 3);
    assert!(terms.iter().all(|t| t.code != "9999"));
}

#[test]
fn terms_without_picker_is_a_parse_error() {
    assert!(matches!(
        parse_terms("<html></html>", &[]),
        Err(RegistrarError::Parse(_))
    ));
}

#[test]
fn strip_html_collapses_whitespace() {
    assert_eq!(strip_html("<p>a <b>b</b></p>"), "a b");
    assert_eq!(strip_html("<div>a</div><div>b</div>"), "a b");
    assert_eq!(strip_html("x<br/>y &amp; z"), "x y & z");
    assert_eq!(strip_html("<br/>"), "");
}

#[test]
fn combined_term_results_take_their_own_srcdb() {
    let raw: serde_json::Value = serde_json::from_str(SEARCH_9999).unwrap();
    let results = raw["results"].as_array().unwrap();
    let (summaries, _) = parse_search(SEARCH_9999, &nyu(), "9999").unwrap();
    assert_eq!(summaries.len(), results.len());
    assert!(summaries.iter().all(|s| s.term != "9999"));
    for (s, r) in summaries.iter().zip(results) {
        assert_eq!(s.term, r["srcdb"].as_str().unwrap());
    }
}

#[test]
fn concrete_term_query_is_unchanged() {
    let (summaries, _) = parse_search(SEARCH, &nyu(), "1268").unwrap();
    assert!(summaries.iter().all(|s| s.term == "1268"));
}

#[test]
fn missing_srcdb_falls_back_to_queried_term() {
    let json = r#"{"results":[{"code":"X 1","title":"T","crn":"1","no":"001"}]}"#;
    let (summaries, meetings) = parse_search(json, &nyu(), "9999").unwrap();
    assert_eq!(summaries[0].term, "9999");
    assert!(meetings.contains_key(&meetings_key("9999", "crn:1")));
}

#[test]
fn meetings_are_keyed_by_term_and_key() {
    let json = r#"{"results":[
        {"crn":"7","srcdb":"1268","meetingTimes":"[{\"meet_day\":\"0\",\"start_time\":\"900\",\"end_time\":\"1015\"}]"},
        {"crn":"7","srcdb":"1268NC"}]}"#;
    let (summaries, meetings) = parse_search(json, &nyu(), "9999").unwrap();
    assert_eq!(summaries.len(), 2);
    assert_eq!(meetings.len(), 2);
    assert_eq!(meetings[&meetings_key("1268", "crn:7")].len(), 1);
    assert!(meetings[&meetings_key("1268NC", "crn:7")].is_empty());
}
