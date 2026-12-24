use std::collections::BTreeMap;
use std::fmt;

use serde::{Deserialize, Serialize};

/// Short stable identifier for a school, e.g. `"nyu"`.
#[derive(Debug, Clone, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize, Deserialize)]
pub struct SchoolId(pub String);

impl fmt::Display for SchoolId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

impl From<&str> for SchoolId {
    fn from(s: &str) -> Self {
        SchoolId(s.to_owned())
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct School {
    pub id: SchoolId,
    /// Human name, e.g. "New York University".
    pub name: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Term {
    /// Registrar-native code, e.g. "1268" or "2026-Fall".
    pub code: String,
    /// Human label, e.g. "Fall 2026".
    pub label: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Query {
    /// A [`Term::code`].
    pub term: String,
    pub keyword: Option<String>,
    pub subject: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CourseSummary {
    pub school: SchoolId,
    /// A [`Term::code`].
    pub term: String,
    /// Opaque registrar-native handle the adapter needs for `details()`.
    pub key: String,
    /// e.g. "ECON-UB 2", "API 101".
    pub code: String,
    pub title: String,
    pub section: Option<String>,
    /// May be empty: some registrars do not publish instructors.
    pub instructors: Vec<String>,
    /// Registrar's own human string, e.g. "TR 11a-12:15p".
    pub meets: Option<String>,
    /// First and last day the section meets, when the registrar publishes them.
    pub start_date: Option<chrono::NaiveDate>,
    pub end_date: Option<chrono::NaiveDate>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Meeting {
    pub weekday: chrono::Weekday,
    pub start: chrono::NaiveTime,
    pub end: chrono::NaiveTime,
    pub location: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CourseDetail {
    pub summary: CourseSummary,
    /// Plain text; HTML already stripped by the adapter.
    pub description: Option<String>,
    pub meetings: Vec<Meeting>,
    /// Public web page for the course, if known.
    pub url: Option<String>,
    /// Anything school-specific worth showing (e.g. "status", "credits").
    pub extra: BTreeMap<String, String>,
}
