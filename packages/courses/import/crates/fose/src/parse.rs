//! Pure parsers for FOSE responses, kept free of I/O so they can be tested against fixtures.

use std::collections::{BTreeMap, HashMap};

use chrono::{NaiveTime, Weekday};
use rookery_courses_registrar::{CourseSummary, Meeting, RegistrarError, Result, SchoolId, Term};
use scraper::{ElementRef, Html, Node, Selector};
use serde::Deserialize;

/// Structured meeting times by [`meetings_key`] of a summary's term and key.
pub type MeetingsByKey = HashMap<String, Vec<Meeting>>;

/// The fields of a `route=details` response that `details()` keeps.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct DetailFields {
    /// Plain-text description, `None` if absent or empty.
    pub description: Option<String>,
    /// HTML-stripped, non-empty school-specific fields: `status`, `credits`,
    /// `instructional_method`, `campus_location`, `notes`, `topic`.
    pub extra: BTreeMap<String, String>,
}

#[derive(Deserialize)]
struct SearchResponse {
    #[serde(default)]
    fatal: Option<String>,
    #[serde(default)]
    results: Vec<SearchResult>,
}

#[derive(Deserialize)]
struct SearchResult {
    #[serde(default)]
    code: String,
    #[serde(default)]
    title: String,
    #[serde(default)]
    crn: String,
    #[serde(default)]
    no: String,
    #[serde(default)]
    meets: String,
    #[serde(default)]
    start_date: String,
    #[serde(default)]
    end_date: String,
    #[serde(default, rename = "meetingTimes")]
    meeting_times: String,
    #[serde(default)]
    instr: String,
    #[serde(default)]
    srcdb: String,
}

#[derive(Deserialize)]
struct MeetingTime {
    #[serde(default)]
    meet_day: String,
    #[serde(default)]
    start_time: String,
    #[serde(default)]
    end_time: String,
}

/// The [`MeetingsByKey`] key for a section: CRNs can repeat across the sub-terms of a combined
/// srcdb, so the concrete term is part of the key.
pub fn meetings_key(term: &str, key: &str) -> String {
    format!("{term}|{key}")
}

fn parse_err(e: impl std::fmt::Display) -> RegistrarError {
    RegistrarError::Parse(e.to_string())
}

fn parse_date(s: &str) -> Option<chrono::NaiveDate> {
    chrono::NaiveDate::parse_from_str(s, "%Y-%m-%d").ok()
}

fn non_empty(s: &str) -> Option<String> {
    let s = s.trim();
    (!s.is_empty()).then(|| s.to_owned())
}

/// Parses a `route=search` response into one summary per section, plus each section's
/// structured meeting times keyed by [`meetings_key`]. Each summary's `term` is the result's own
/// `srcdb` (concrete, even when `term` is a combined alias), falling back to `term` if absent.
pub fn parse_search(
    json: &str,
    school: &SchoolId,
    term: &str,
) -> Result<(Vec<CourseSummary>, MeetingsByKey)> {
    let resp: SearchResponse = serde_json::from_str(json).map_err(parse_err)?;
    if let Some(fatal) = resp.fatal {
        return Err(RegistrarError::Parse(format!("registrar error: {fatal}")));
    }
    let mut summaries = Vec::with_capacity(resp.results.len());
    let mut meetings = HashMap::with_capacity(resp.results.len());
    for r in resp.results {
        let key = format!("crn:{}", r.crn);
        let result_term = non_empty(&r.srcdb).unwrap_or_else(|| term.to_owned());
        meetings.insert(
            meetings_key(&result_term, &key),
            parse_meeting_times(&r.meeting_times)?,
        );
        summaries.push(CourseSummary {
            school: school.clone(),
            term: result_term,
            key,
            code: r.code,
            title: r.title,
            section: non_empty(&r.no),
            instructors: r
                .instr
                .split(',')
                .map(str::trim)
                .filter(|s| !s.is_empty())
                .map(str::to_owned)
                .collect(),
            meets: non_empty(&r.meets),
            start_date: parse_date(&r.start_date),
            end_date: parse_date(&r.end_date),
        });
    }
    Ok((summaries, meetings))
}

/// Parses FOSE's `meetingTimes`, a JSON array encoded as a string (`""` and `"[]"` mean none).
/// Entries with an unknown day or an unreadable time are skipped.
fn parse_meeting_times(raw: &str) -> Result<Vec<Meeting>> {
    if raw.trim().is_empty() {
        return Ok(vec![]);
    }
    let times: Vec<MeetingTime> = serde_json::from_str(raw).map_err(parse_err)?;
    Ok(times
        .iter()
        .filter_map(|t| {
            Some(Meeting {
                weekday: weekday(&t.meet_day)?,
                start: hhmm(&t.start_time)?,
                end: hhmm(&t.end_time)?,
                location: None,
            })
        })
        .collect())
}

/// FOSE numbers days from 0 = Monday.
fn weekday(day: &str) -> Option<Weekday> {
    let n: u8 = day.trim().parse().ok()?;
    (n < 7).then(|| Weekday::try_from(n).ok()).flatten()
}

/// Parses `HHMM` (or `HMM`) into a time.
fn hhmm(s: &str) -> Option<NaiveTime> {
    let n: u32 = s.trim().parse().ok()?;
    NaiveTime::from_hms_opt(n / 100, n % 100, 0)
}

/// Parses a `route=details` response. A response carrying `fatal` is an error.
pub fn parse_details(json: &str) -> Result<DetailFields> {
    let v: serde_json::Value = serde_json::from_str(json).map_err(parse_err)?;
    let obj = v
        .as_object()
        .ok_or_else(|| parse_err("details response is not an object"))?;
    if let Some(fatal) = obj.get("fatal") {
        let msg = fatal
            .as_str()
            .map_or_else(|| fatal.to_string(), str::to_owned);
        return Err(RegistrarError::Parse(format!("registrar error: {msg}")));
    }
    let field = |k: &str| {
        obj.get(k)
            .and_then(serde_json::Value::as_str)
            .map(strip_html)
            .filter(|s| !s.is_empty())
    };
    let mut extra = BTreeMap::new();
    for (src, dst) in [
        ("status", "status"),
        ("hours_html", "credits"),
        ("instructional_method", "instructional_method"),
        ("campus_location", "campus_location"),
        ("clssnotes", "notes"),
        ("topic", "topic"),
    ] {
        if let Some(v) = field(src) {
            extra.insert(dst.to_owned(), v);
        }
    }
    Ok(DetailFields {
        description: field("description"),
        extra,
    })
}

/// Parses the terms from the class-search page's `<select id="crit-srcdb">`, in page order,
/// dropping any whose code is in `skip`.
pub fn parse_terms(html: &str, skip: &[String]) -> Result<Vec<Term>> {
    let doc = Html::parse_document(html);
    let select = Selector::parse("select#crit-srcdb").expect("valid selector");
    let option = Selector::parse("option").expect("valid selector");
    let select = doc
        .select(&select)
        .next()
        .ok_or_else(|| parse_err("no <select id=\"crit-srcdb\"> on class-search page"))?;
    Ok(select
        .select(&option)
        .filter_map(|o| {
            let code = o.value().attr("value")?.trim();
            if code.is_empty() || skip.iter().any(|s| s == code) {
                return None;
            }
            Some(Term {
                code: code.to_owned(),
                label: o.text().collect::<String>().trim().to_owned(),
            })
        })
        .collect())
}

/// Strips HTML to plain text, collapsing whitespace. Block elements and `<br>` separate words.
pub fn strip_html(html: &str) -> String {
    let frag = Html::parse_fragment(html);
    let mut out = String::new();
    push_text(frag.root_element(), &mut out);
    out.split_whitespace().collect::<Vec<_>>().join(" ")
}

fn push_text(el: ElementRef<'_>, out: &mut String) {
    for child in el.children() {
        match child.value() {
            Node::Text(t) => out.push_str(t),
            Node::Element(e) => {
                let block = matches!(
                    e.name(),
                    "br" | "p"
                        | "div"
                        | "li"
                        | "tr"
                        | "td"
                        | "th"
                        | "h1"
                        | "h2"
                        | "h3"
                        | "h4"
                        | "h5"
                        | "h6"
                        | "ul"
                        | "ol"
                        | "table"
                );
                if block {
                    out.push(' ');
                }
                if let Some(child) = ElementRef::wrap(child) {
                    push_text(child, out);
                }
                if block {
                    out.push(' ');
                }
            }
            _ => {}
        }
    }
}
