//! The serde types of a course file and the mapping from a registrar's `CourseDetail`.

use std::collections::BTreeMap;

use chrono::{DateTime, NaiveDate, Utc};
use rookery_courses_registrar::{CourseDetail, CourseSummary};
use serde::{Deserialize, Serialize};

use crate::store::slugify;

/// The `$id` of the course schema, written as each file's `$schema`.
pub const SCHEMA_URI: &str = "https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json";

/// The kind id of a course, written as each file's `kinds`.
pub const KIND_URI: &str =
    "https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json#/$defs/course";

/// The format version `data.schemaVersion` carries. Version 1 kept the scalar facts in
/// `data`; reading one moves them into their `course-*` tags.
pub const SCHEMA_VERSION: u32 = 2;

/// The tags holding a course's scalar facts. Strings unless noted.
pub const TAG_SCHOOL: &str = "course-school";
pub const TAG_TERM: &str = "course-term";
pub const TAG_TERM_LABEL: &str = "course-term-label";
pub const TAG_CODE: &str = "course-code";
pub const TAG_SECTION: &str = "course-section";
/// An array of strings, absent when there are none.
pub const TAG_INSTRUCTORS: &str = "course-instructors";
pub const TAG_URL: &str = "course-url";
pub const TAG_REGISTRAR_KEY: &str = "course-registrar-key";
/// A `YYYY-MM-DD` date, absent when the registrar does not publish it.
pub const TAG_START: &str = "course-start";
/// A `YYYY-MM-DD` date, absent when the registrar does not publish it.
pub const TAG_END: &str = "course-end";
/// A date-time, present only while the section is withdrawn.
pub const TAG_WITHDRAWN: &str = "course-withdrawn";

/// The scalar tags the registrar owns, replaced wholesale on every import.
const REGISTRAR_TAGS: [&str; 11] = [
    TAG_SCHOOL,
    TAG_TERM,
    TAG_TERM_LABEL,
    TAG_CODE,
    TAG_SECTION,
    TAG_INSTRUCTORS,
    TAG_URL,
    TAG_REGISTRAR_KEY,
    TAG_START,
    TAG_END,
    TAG_WITHDRAWN,
];

fn is_empty_fact(v: &serde_json::Value) -> bool {
    v.as_str().is_some_and(str::is_empty) || v.as_array().is_some_and(Vec::is_empty)
}

/// A course section as an idea: core's top-level keys, its scalar facts as `course-*` tags,
/// and the nested registrar material under `data`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(from = "RawCourseFile")]
pub struct CourseFile {
    #[serde(rename = "$schema")]
    pub schema: String,
    #[serde(default)]
    pub kinds: Vec<String>,
    pub name: String,
    pub title: String,
    pub tags: BTreeMap<String, Option<serde_json::Value>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub created: Option<String>,
    pub data: CourseRecord,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct CourseRecord {
    pub schema_version: u32,
    pub name: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub description: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub fetched_at: Option<DateTime<Utc>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub details_fetched_at: Option<DateTime<Utc>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub updated_at: Option<DateTime<Utc>>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub meetings: Vec<Meeting>,
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub registrar_extra: BTreeMap<String, String>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub weeks: Vec<Week>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub assignments: Vec<Assignment>,
}

impl CourseRecord {
    /// A record with only its name and format version set.
    pub fn new(name: impl Into<String>) -> Self {
        CourseRecord {
            schema_version: SCHEMA_VERSION,
            name: name.into(),
            description: None,
            fetched_at: None,
            details_fetched_at: None,
            updated_at: None,
            meetings: Vec::new(),
            registrar_extra: BTreeMap::new(),
            weeks: Vec::new(),
            assignments: Vec::new(),
        }
    }
}

/// A course file as read from disk, of any format version. Every read goes through it, so a
/// `CourseFile` in memory is always the current version.
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct RawCourseFile {
    #[serde(rename = "$schema")]
    schema: String,
    #[serde(default)]
    kinds: Vec<String>,
    name: String,
    title: String,
    tags: BTreeMap<String, Option<serde_json::Value>>,
    #[serde(default)]
    created: Option<String>,
    data: RawRecord,
}

/// `CourseRecord` plus the scalar facts version 1 kept in `data`.
#[derive(Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
struct RawRecord {
    /// Read only to require it; the in-memory file is always `SCHEMA_VERSION`.
    #[serde(rename = "schemaVersion")]
    _schema_version: u32,
    name: String,
    #[serde(default)]
    description: Option<String>,
    #[serde(default)]
    fetched_at: Option<DateTime<Utc>>,
    #[serde(default)]
    details_fetched_at: Option<DateTime<Utc>>,
    #[serde(default)]
    updated_at: Option<DateTime<Utc>>,
    #[serde(default)]
    meetings: Vec<Meeting>,
    #[serde(default)]
    registrar_extra: BTreeMap<String, String>,
    #[serde(default)]
    weeks: Vec<Week>,
    #[serde(default)]
    assignments: Vec<Assignment>,
    #[serde(default)]
    school: Option<String>,
    #[serde(default)]
    term_code: Option<String>,
    #[serde(default)]
    term_label: Option<String>,
    #[serde(default)]
    course_code: Option<String>,
    #[serde(default)]
    section: Option<String>,
    #[serde(default)]
    instructors: Vec<String>,
    #[serde(default)]
    url: Option<String>,
    #[serde(default)]
    registrar_key: Option<String>,
    #[serde(default)]
    withdrawn_at: Option<DateTime<Utc>>,
}

impl From<RawCourseFile> for CourseFile {
    /// Moves each version-1 fact into its tag, unless the tag is already set.
    fn from(raw: RawCourseFile) -> Self {
        let d = raw.data;
        let mut tags = raw.tags;
        let legacy = [
            (TAG_SCHOOL, d.school.map(Into::into)),
            (TAG_TERM, d.term_code.map(Into::into)),
            (TAG_TERM_LABEL, d.term_label.map(Into::into)),
            (TAG_CODE, d.course_code.map(Into::into)),
            (TAG_SECTION, d.section.map(Into::into)),
            (
                TAG_INSTRUCTORS,
                (!d.instructors.is_empty()).then(|| d.instructors.into()),
            ),
            (TAG_URL, d.url.map(Into::into)),
            (TAG_REGISTRAR_KEY, d.registrar_key.map(Into::into)),
            (TAG_WITHDRAWN, d.withdrawn_at.map(date_time_value)),
        ];
        for (tag, value) in legacy {
            if let Some(v) = value {
                tags.entry(tag.to_owned()).or_insert(Some(v));
            }
        }
        CourseFile {
            schema: raw.schema,
            kinds: raw.kinds,
            name: raw.name,
            title: raw.title,
            tags,
            created: raw.created,
            data: CourseRecord {
                schema_version: SCHEMA_VERSION,
                name: d.name,
                description: d.description,
                fetched_at: d.fetched_at,
                details_fetched_at: d.details_fetched_at,
                updated_at: d.updated_at,
                meetings: d.meetings,
                registrar_extra: d.registrar_extra,
                weeks: d.weeks,
                assignments: d.assignments,
            },
        }
    }
}

fn date_time_value(t: DateTime<Utc>) -> serde_json::Value {
    serde_json::to_value(t).expect("a date-time serializes")
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct Meeting {
    pub weekday: Weekday,
    /// 24-hour `HH:MM`.
    pub start: String,
    pub end: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub location: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Weekday {
    Mon,
    Tue,
    Wed,
    Thu,
    Fri,
    Sat,
    Sun,
}

impl From<chrono::Weekday> for Weekday {
    fn from(w: chrono::Weekday) -> Self {
        match w {
            chrono::Weekday::Mon => Weekday::Mon,
            chrono::Weekday::Tue => Weekday::Tue,
            chrono::Weekday::Wed => Weekday::Wed,
            chrono::Weekday::Thu => Weekday::Thu,
            chrono::Weekday::Fri => Weekday::Fri,
            chrono::Weekday::Sat => Weekday::Sat,
            chrono::Weekday::Sun => Weekday::Sun,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct Week {
    pub number: u32,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub date: Option<NaiveDate>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub topic: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub notes: Option<String>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub readings: Vec<Reading>,
}

/// A reading carries a library `id`, a free `text`, or both.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct Reading {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub text: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub locator: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub label: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub required: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub note: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct Assignment {
    pub title: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub due: Option<NaiveDate>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub week: Option<u32>,
    /// Share of the final grade, 0 to 1.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub weight: Option<f64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub description: Option<String>,
}

impl CourseFile {
    /// Builds a minimal file from a listing row: no description, meetings or details stamp.
    pub fn from_summary(s: &CourseSummary, term_label: Option<&str>, now: DateTime<Utc>) -> Self {
        let name = slugify(&match &s.section {
            Some(sec) => format!("{}-{}-{}-{}", s.school, s.term, s.code, sec),
            None => format!("{}-{}-{}", s.school, s.term, s.code),
        });
        let mut file = CourseFile::new(
            &s.school.0,
            name,
            format!("{} {}", s.code, s.title),
            CourseRecord::new(s.title.clone()),
            now,
        );
        file.set_term_code(Some(&s.term));
        file.set_str(TAG_TERM_LABEL, term_label);
        file.set_str(TAG_REGISTRAR_KEY, Some(&s.key));
        file.set_str(TAG_CODE, Some(&s.code));
        file.set_str(TAG_SECTION, s.section.as_deref());
        file.set_instructors(&s.instructors);
        file.set_start_date(s.start_date);
        file.set_end_date(s.end_date);
        file.data.fetched_at = Some(now);
        file
    }

    /// A file of `school` carrying `course` and `school-<school>`, stamped `created` at `now`.
    pub fn new(
        school: &str,
        name: String,
        title: String,
        data: CourseRecord,
        now: DateTime<Utc>,
    ) -> Self {
        let mut file = CourseFile {
            schema: SCHEMA_URI.to_owned(),
            kinds: vec![KIND_URI.to_owned()],
            name,
            title,
            tags: [
                ("course".to_owned(), None),
                (format!("school-{}", slugify(school)), None),
            ]
            .into_iter()
            .collect(),
            created: Some(now.format("%Y-%m-%dT%H:%M:%S").to_string()),
            data,
        };
        file.set_str(TAG_SCHOOL, Some(school));
        file
    }

    /// Builds a file from freshly fetched registrar data.
    pub fn from_detail(
        detail: &CourseDetail,
        term_label: Option<&str>,
        now: DateTime<Utc>,
    ) -> Self {
        let mut file = Self::from_summary(&detail.summary, term_label, now);
        file.set_str(TAG_URL, detail.url.as_deref());
        let d = &mut file.data;
        d.description = detail.description.clone();
        d.details_fetched_at = Some(now);
        d.meetings = detail
            .meetings
            .iter()
            .map(|m| Meeting {
                weekday: m.weekday.into(),
                start: m.start.format("%H:%M").to_string(),
                end: m.end.format("%H:%M").to_string(),
                location: m.location.clone(),
            })
            .collect();
        d.registrar_extra = detail.extra.clone();
        file
    }

    fn str_tag(&self, tag: &str) -> Option<&str> {
        self.tags.get(tag)?.as_ref()?.as_str()
    }

    /// Sets a string tag, or removes it for `None`.
    pub fn set_str(&mut self, tag: &str, value: Option<&str>) {
        match value {
            Some(v) => self.tags.insert(tag.to_owned(), Some(v.into())),
            None => self.tags.remove(tag),
        };
    }

    pub fn school(&self) -> Option<&str> {
        self.str_tag(TAG_SCHOOL)
    }

    pub fn term_code(&self) -> Option<&str> {
        self.str_tag(TAG_TERM)
    }

    /// Sets `course-term` and the `term-<term>` presence tag that follows it.
    pub fn set_term_code(&mut self, term: Option<&str>) {
        if let Some(old) = self.term_code().map(|t| format!("term-{}", slugify(t))) {
            self.tags.remove(&old);
        }
        if let Some(t) = term {
            self.tags.insert(format!("term-{}", slugify(t)), None);
        }
        self.set_str(TAG_TERM, term);
    }

    pub fn term_label(&self) -> Option<&str> {
        self.str_tag(TAG_TERM_LABEL)
    }

    pub fn course_code(&self) -> Option<&str> {
        self.str_tag(TAG_CODE)
    }

    pub fn section(&self) -> Option<&str> {
        self.str_tag(TAG_SECTION)
    }

    pub fn url(&self) -> Option<&str> {
        self.str_tag(TAG_URL)
    }

    pub fn registrar_key(&self) -> Option<&str> {
        self.str_tag(TAG_REGISTRAR_KEY)
    }

    pub fn instructors(&self) -> Vec<String> {
        self.tags
            .get(TAG_INSTRUCTORS)
            .cloned()
            .flatten()
            .and_then(|v| serde_json::from_value(v).ok())
            .unwrap_or_default()
    }

    /// Sets `course-instructors`, removing it when `names` is empty.
    pub fn set_instructors(&mut self, names: &[String]) {
        if names.is_empty() {
            self.tags.remove(TAG_INSTRUCTORS);
        } else {
            self.tags
                .insert(TAG_INSTRUCTORS.to_owned(), Some(names.to_vec().into()));
        }
    }

    pub fn start_date(&self) -> Option<NaiveDate> {
        self.date_tag(TAG_START)
    }

    pub fn end_date(&self) -> Option<NaiveDate> {
        self.date_tag(TAG_END)
    }

    pub fn set_start_date(&mut self, date: Option<NaiveDate>) {
        self.set_str(TAG_START, date.map(|d| d.to_string()).as_deref());
    }

    pub fn set_end_date(&mut self, date: Option<NaiveDate>) {
        self.set_str(TAG_END, date.map(|d| d.to_string()).as_deref());
    }

    fn date_tag(&self, tag: &str) -> Option<NaiveDate> {
        NaiveDate::parse_from_str(self.str_tag(tag)?, "%Y-%m-%d").ok()
    }

    pub fn withdrawn_at(&self) -> Option<DateTime<Utc>> {
        let v = self.tags.get(TAG_WITHDRAWN)?.clone()?;
        serde_json::from_value(v).ok()
    }

    /// Adds `course-withdrawn` at `at`, or removes it for `None`.
    pub fn set_withdrawn_at(&mut self, at: Option<DateTime<Utc>>) {
        match at {
            Some(t) => self
                .tags
                .insert(TAG_WITHDRAWN.to_owned(), Some(date_time_value(t))),
            None => self.tags.remove(TAG_WITHDRAWN),
        };
    }

    /// Refreshes the registrar-owned fields from `fresh`, keeping this file's `created`,
    /// `weeks` and `assignments`.
    ///
    /// The registrar owns [`REGISTRAR_TAGS`] and the `term-<term>` presence tag: each import
    /// replaces them wholesale, so a fact the registrar stops sending is removed. An empty
    /// string or empty list counts as not sent. A summary-only import carries no URL, so
    /// `course-url` is cleared only by an import that fetched details or sent a URL. The term
    /// label is absent only when the label lookup failed, so `course-term-label` keeps its old
    /// value when the fresh file has none. Every
    /// other tag, hand-added ones included, is kept. `course-withdrawn` always takes the fresh
    /// value. Description and meetings follow the `course-url` rule: an import that fetched
    /// details replaces them wholesale, clearing what the registrar no longer sends, and a
    /// summary-only import keeps the old values. Name and the other `data` fields keep their
    /// old value when the fresh one is empty or absent.
    pub(crate) fn merge_from_registrar(&mut self, mut fresh: CourseFile) {
        let sent_url = fresh.str_tag(TAG_URL).is_some_and(|u| !u.is_empty());
        let keep_url = !sent_url && fresh.data.details_fetched_at.is_none();
        let keep_label = fresh.str_tag(TAG_TERM_LABEL).is_none_or(str::is_empty);
        if let Some(old) = self.term_code().map(|t| format!("term-{}", slugify(t))) {
            self.tags.remove(&old);
        }
        for tag in REGISTRAR_TAGS {
            if (tag == TAG_URL && keep_url) || (tag == TAG_TERM_LABEL && keep_label) {
                continue;
            }
            self.tags.remove(tag);
            if let Some(v) = fresh.tags.remove(tag)
                && !v.as_ref().is_some_and(is_empty_fact)
            {
                self.tags.insert(tag.to_owned(), v);
            }
        }
        for (tag, v) in std::mem::take(&mut fresh.tags) {
            if tag.starts_with("term-") {
                self.tags.insert(tag, v);
            }
        }
        self.title = fresh.title;
        let (d, f) = (&mut self.data, fresh.data);
        if !f.name.is_empty() {
            d.name = f.name;
        }
        let detailed = f.details_fetched_at.is_some();
        if detailed {
            d.description = f.description.filter(|t| !t.is_empty());
            d.meetings = f.meetings;
        }
        if f.fetched_at.is_some() {
            d.fetched_at = f.fetched_at;
        }
        if f.details_fetched_at.is_some() {
            d.details_fetched_at = f.details_fetched_at;
        }
        if !f.registrar_extra.is_empty() {
            d.registrar_extra = f.registrar_extra;
        }
    }

    /// The file with its fetch bookkeeping cleared, for deciding whether a refresh changed it.
    pub(crate) fn content(&self) -> CourseFile {
        let mut c = self.clone();
        c.data.fetched_at = None;
        c.data.details_fetched_at = None;
        c.data.updated_at = None;
        c
    }
}
