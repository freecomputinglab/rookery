//! The serde types of a course file and the mapping from a registrar's `CourseDetail`.

use std::collections::BTreeMap;

use chrono::{DateTime, NaiveDate, Utc};
use rookery_courses_registrar::{CourseDetail, CourseSummary};
use serde::{Deserialize, Serialize};

use crate::store::slugify;

/// The `$id` of the course schema, written as each file's `$schema`.
pub const SCHEMA_URI: &str =
    "https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json";

/// The kind id of a course, written as each file's `kinds`.
pub const KIND_URI: &str =
    "https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json#/$defs/course";

/// The format version `data.schemaVersion` carries.
pub const SCHEMA_VERSION: u32 = 1;

/// A course section as an idea: core's top-level keys, the course under `data`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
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
    pub school: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub term_code: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub term_label: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub registrar_key: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub course_code: Option<String>,
    pub name: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub section: Option<String>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub instructors: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub description: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub url: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub fetched_at: Option<DateTime<Utc>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub details_fetched_at: Option<DateTime<Utc>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub withdrawn_at: Option<DateTime<Utc>>,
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
        let tags = [
            "course".to_owned(),
            format!("school-{}", slugify(&s.school.0)),
            format!("term-{}", slugify(&s.term)),
        ]
        .into_iter()
        .map(|t| (t, None))
        .collect();
        CourseFile {
            schema: SCHEMA_URI.to_owned(),
            kinds: vec![KIND_URI.to_owned()],
            name,
            title: format!("{} {}", s.code, s.title),
            tags,
            created: Some(now.format("%Y-%m-%dT%H:%M:%SZ").to_string()),
            data: CourseRecord {
                schema_version: SCHEMA_VERSION,
                school: s.school.0.clone(),
                term_code: Some(s.term.clone()),
                term_label: term_label.map(str::to_owned),
                registrar_key: Some(s.key.clone()),
                course_code: Some(s.code.clone()),
                name: s.title.clone(),
                section: s.section.clone(),
                instructors: s.instructors.clone(),
                description: None,
                url: None,
                fetched_at: Some(now),
                details_fetched_at: None,
                withdrawn_at: None,
                updated_at: None,
                meetings: Vec::new(),
                registrar_extra: BTreeMap::new(),
                weeks: Vec::new(),
                assignments: Vec::new(),
            },
        }
    }

    /// Builds a file from freshly fetched registrar data.
    pub fn from_detail(
        detail: &CourseDetail,
        term_label: Option<&str>,
        now: DateTime<Utc>,
    ) -> Self {
        let mut file = Self::from_summary(&detail.summary, term_label, now);
        let d = &mut file.data;
        d.description = detail.description.clone();
        d.url = detail.url.clone();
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

    /// Refreshes the registrar-owned fields from `fresh`, keeping this file's `created`,
    /// `weeks` and `assignments`. Fresh fields that are empty or absent leave the old value.
    pub(crate) fn merge_from_registrar(&mut self, fresh: CourseFile) {
        self.title = fresh.title;
        self.tags.extend(fresh.tags);
        let (d, f) = (&mut self.data, fresh.data);
        if !f.name.is_empty() {
            d.name = f.name;
        }
        if f.registrar_key.as_deref().is_some_and(|k| !k.is_empty()) {
            d.registrar_key = f.registrar_key;
        }
        if f.course_code.as_deref().is_some_and(|c| !c.is_empty()) {
            d.course_code = f.course_code;
        }
        d.withdrawn_at = f.withdrawn_at;
        if f.term_label.is_some() {
            d.term_label = f.term_label;
        }
        if f.section.is_some() {
            d.section = f.section;
        }
        if f.description.is_some() {
            d.description = f.description;
        }
        if f.url.is_some() {
            d.url = f.url;
        }
        if f.fetched_at.is_some() {
            d.fetched_at = f.fetched_at;
        }
        if f.details_fetched_at.is_some() {
            d.details_fetched_at = f.details_fetched_at;
        }
        if !f.meetings.is_empty() {
            d.meetings = f.meetings;
        }
        if !f.instructors.is_empty() {
            d.instructors = f.instructors;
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
