//! In-memory [`Registrar`] for tests of downstream crates.

use std::collections::BTreeMap;

use chrono::{NaiveTime, Weekday};

use crate::error::{RegistrarError, Result};
use crate::model::{CourseDetail, CourseSummary, Meeting, Query, School, SchoolId, Term};
use crate::registrar::{BulkAccess, Registrar};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MockRegistrar {
    pub school: School,
    pub terms: Vec<Term>,
    pub courses: Vec<CourseDetail>,
}

impl MockRegistrar {
    /// A small fixed catalog: "Mock University", two terms, three Fall 2026 courses.
    pub fn sample() -> Self {
        let id = SchoolId::from("mock");
        let term = "2026F";
        let course = |key: &str,
                      code: &str,
                      title: &str,
                      instructors: &[&str],
                      meets: &str,
                      weekday: Weekday,
                      (sh, sm): (u32, u32),
                      (eh, em): (u32, u32),
                      description: &str| CourseDetail {
            summary: CourseSummary {
                school: id.clone(),
                term: term.to_owned(),
                key: key.to_owned(),
                code: code.to_owned(),
                title: title.to_owned(),
                section: Some("001".to_owned()),
                instructors: instructors.iter().map(|s| (*s).to_owned()).collect(),
                meets: Some(meets.to_owned()),
                start_date: None,
                end_date: None,
            },
            description: Some(description.to_owned()),
            meetings: vec![Meeting {
                weekday,
                start: NaiveTime::from_hms_opt(sh, sm, 0).expect("valid time"),
                end: NaiveTime::from_hms_opt(eh, em, 0).expect("valid time"),
                location: Some("Main Hall 101".to_owned()),
            }],
            url: Some(format!("https://mock.example.edu/courses/{key}")),
            extra: BTreeMap::from([("credits".to_owned(), "4".to_owned())]),
        };
        Self {
            school: School {
                id: id.clone(),
                name: "Mock University".to_owned(),
            },
            terms: vec![
                Term {
                    code: "2026F".to_owned(),
                    label: "Fall 2026".to_owned(),
                },
                Term {
                    code: "2026S".to_owned(),
                    label: "Spring 2026".to_owned(),
                },
            ],
            courses: vec![
                course(
                    "econ-101-001",
                    "ECON 101",
                    "Principles of Economics",
                    &["Ada Smith"],
                    "MW 9a-10:15a",
                    Weekday::Mon,
                    (9, 0),
                    (10, 15),
                    "Supply, demand, and the logic of markets.",
                ),
                course(
                    "hist-210-001",
                    "HIST 210",
                    "History of the Atlantic World",
                    &[],
                    "TR 11a-12:15p",
                    Weekday::Tue,
                    (11, 0),
                    (12, 15),
                    "Empires, trade, and migration across the Atlantic, 1450-1850.",
                ),
                course(
                    "cs-150-001",
                    "CS 150",
                    "Introduction to Programming",
                    &["Grace Lin", "Alan Ture"],
                    "F 2p-4:45p",
                    Weekday::Fri,
                    (14, 0),
                    (16, 45),
                    "Programming fundamentals in a modern language.",
                ),
            ],
        }
    }
}

#[async_trait::async_trait]
impl Registrar for MockRegistrar {
    fn school(&self) -> School {
        self.school.clone()
    }

    async fn bulk_access(&self) -> BulkAccess {
        BulkAccess::Allowed
    }

    async fn terms(&self) -> Result<Vec<Term>> {
        Ok(self.terms.clone())
    }

    async fn search(&self, query: &Query) -> Result<Vec<CourseSummary>> {
        let keyword = query.keyword.as_ref().map(|k| k.to_lowercase());
        Ok(self
            .courses
            .iter()
            .map(|c| &c.summary)
            .filter(|s| s.term == query.term)
            .filter(|s| {
                keyword.as_ref().is_none_or(|k| {
                    s.code.to_lowercase().contains(k) || s.title.to_lowercase().contains(k)
                })
            })
            .filter(|s| {
                query
                    .subject
                    .as_ref()
                    .is_none_or(|sub| s.code.starts_with(sub.as_str()))
            })
            .cloned()
            .collect())
    }

    async fn details(&self, course: &CourseSummary) -> Result<CourseDetail> {
        self.courses
            .iter()
            .find(|c| c.summary.key == course.key)
            .cloned()
            .ok_or_else(|| RegistrarError::NotFound(course.key.clone()))
    }
}

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use super::*;
    use crate::registrar::Registry;

    fn query(term: &str, keyword: Option<&str>, subject: Option<&str>) -> Query {
        Query {
            term: term.to_owned(),
            keyword: keyword.map(str::to_owned),
            subject: subject.map(str::to_owned),
        }
    }

    #[tokio::test]
    async fn keyword_search_is_case_insensitive() {
        let m = MockRegistrar::sample();
        let hits = m
            .search(&query("2026F", Some("ATLANTIC"), None))
            .await
            .unwrap();
        assert_eq!(hits.len(), 1);
        assert_eq!(hits[0].code, "HIST 210");
        let hits = m.search(&query("2026F", Some("econ"), None)).await.unwrap();
        assert_eq!(hits.len(), 1);
        assert_eq!(hits[0].code, "ECON 101");
    }

    #[tokio::test]
    async fn subject_filter_matches_code_prefix() {
        let m = MockRegistrar::sample();
        let hits = m.search(&query("2026F", None, Some("CS"))).await.unwrap();
        assert_eq!(hits.len(), 1);
        assert_eq!(hits[0].code, "CS 150");
    }

    #[tokio::test]
    async fn term_filter_excludes_other_terms() {
        let mut m = MockRegistrar::sample();
        let mut spring = m.courses[0].clone();
        spring.summary.term = "2026S".to_owned();
        spring.summary.key = "econ-101-spring".to_owned();
        m.courses.push(spring);

        let fall = m.search(&query("2026F", None, None)).await.unwrap();
        assert_eq!(fall.len(), 3);
        assert!(fall.iter().all(|s| s.term == "2026F"));
        let spring = m.search(&query("2026S", None, None)).await.unwrap();
        assert_eq!(spring.len(), 1);
        assert_eq!(spring[0].key, "econ-101-spring");
    }

    #[tokio::test]
    async fn details_on_unknown_key_is_not_found() {
        let m = MockRegistrar::sample();
        let mut s = m.courses[0].summary.clone();
        let found = m.details(&s).await.unwrap();
        assert_eq!(found.summary.key, s.key);

        s.key = "nope".to_owned();
        match m.details(&s).await {
            Err(RegistrarError::NotFound(k)) => assert_eq!(k, "nope"),
            other => panic!("expected NotFound, got {other:?}"),
        }
    }

    #[tokio::test]
    async fn registry_gets_by_id_and_lists_schools_sorted() {
        let mock = MockRegistrar::sample();
        let mut other = MockRegistrar::sample();
        other.school = School {
            id: SchoolId::from("other"),
            name: "Other College".to_owned(),
        };

        let mut reg = Registry::new();
        reg.register(Arc::new(other));
        reg.register(Arc::new(mock));

        let found = reg.get(&SchoolId::from("mock")).expect("mock registered");
        assert_eq!(found.school().name, "Mock University");
        assert!(reg.get(&SchoolId::from("missing")).is_none());

        let ids: Vec<_> = reg.schools().into_iter().map(|s| s.id.0).collect();
        assert_eq!(ids, ["mock", "other"]);
        assert_eq!(reg.all().len(), 2);
    }

    #[test]
    fn sample_has_a_course_without_instructors() {
        let m = MockRegistrar::sample();
        assert_eq!(m.courses.len(), 3);
        assert!(m.courses.iter().any(|c| c.summary.instructors.is_empty()));
        assert!(m.courses.iter().all(|c| c.meetings.len() == 1));
    }

    #[tokio::test]
    async fn bulk_access_is_allowed() {
        assert_eq!(
            MockRegistrar::sample().bulk_access().await,
            BulkAccess::Allowed
        );
    }
}
