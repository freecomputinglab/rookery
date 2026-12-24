//! Generic client for Leepfrog CourseLeaf "FOSE" class-search APIs.
//!
//! Every CourseLeaf school runs the same API, so a school adapter is just a [`FoseConfig`]
//! passed to [`FoseRegistrar::new`].

pub mod http;
pub mod parse;
pub mod robots;

use std::collections::HashMap;
use std::sync::Mutex;

use rookery_courses_registrar::{
    BulkAccess, CourseDetail, CourseSummary, Meeting, Query, Registrar, RegistrarError, Result,
    School, Term, USER_AGENT,
};
use serde_json::json;

/// Everything school-specific about a FOSE class search.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FoseConfig {
    pub school: School,
    /// Class-search page, with trailing slash, e.g. `https://bulletins.nyu.edu/class-search/`.
    /// The API lives at `{base_url}api/`.
    pub base_url: String,
    /// Term codes in the page's term picker to leave out of [`Registrar::terms`].
    pub skip_term_codes: Vec<String>,
}

/// A [`Registrar`] backed by a FOSE class-search API.
pub struct FoseRegistrar {
    config: FoseConfig,
    client: reqwest::Client,
    /// Structured meeting times seen by `search()`, by course key; the details route has none.
    meetings: Mutex<HashMap<String, Vec<Meeting>>>,
}

impl FoseRegistrar {
    pub fn new(config: FoseConfig) -> Self {
        let client = reqwest::Client::builder()
            .user_agent(USER_AGENT)
            .build()
            .expect("HTTP client builds with default TLS settings");
        Self {
            config,
            client,
            meetings: Mutex::new(HashMap::new()),
        }
    }

    pub fn config(&self) -> &FoseConfig {
        &self.config
    }

    fn api_url(&self, route: &str) -> String {
        format!("{}api/?page=fose&route={route}", self.config.base_url)
    }

    /// Sends a request and returns its body, mapping bot challenges to `Blocked`.
    async fn send(&self, req: reqwest::RequestBuilder) -> Result<String> {
        let resp = req
            .send()
            .await
            .map_err(|e| RegistrarError::Http(e.to_string()))?;
        http::check_waf(&resp, &self.config.school.id)?;
        let resp = resp
            .error_for_status()
            .map_err(|e| RegistrarError::Http(e.to_string()))?;
        resp.text()
            .await
            .map_err(|e| RegistrarError::Http(e.to_string()))
    }

    async fn post(&self, route: &str, body: serde_json::Value) -> Result<String> {
        self.send(self.client.post(self.api_url(route)).json(&body))
            .await
    }

    /// Meeting times for `course`, searching for them when no `search()` has seen it yet.
    async fn meetings_for(&self, course: &CourseSummary) -> Result<Vec<Meeting>> {
        let key = parse::meetings_key(&course.term, &course.key);
        if let Some(found) = self.meetings().get(&key) {
            return Ok(found.clone());
        }
        let query = Query {
            term: course.term.clone(),
            keyword: Some(course.code.clone()),
            subject: None,
        };
        match self.search(&query).await {
            Ok(_) => {}
            Err(e @ RegistrarError::Blocked { .. }) => return Err(e),
            Err(_) => return Ok(Vec::new()),
        }
        Ok(self.meetings().get(&key).cloned().unwrap_or_default())
    }

    fn meetings(&self) -> std::sync::MutexGuard<'_, HashMap<String, Vec<Meeting>>> {
        self.meetings.lock().unwrap_or_else(|e| e.into_inner())
    }
}

#[async_trait::async_trait]
impl Registrar for FoseRegistrar {
    fn school(&self) -> School {
        self.config.school.clone()
    }

    async fn terms(&self) -> Result<Vec<Term>> {
        let html = self.send(self.client.get(&self.config.base_url)).await?;
        parse::parse_terms(&html, &self.config.skip_term_codes)
    }

    async fn search(&self, query: &Query) -> Result<Vec<CourseSummary>> {
        let mut criteria = Vec::new();
        if let Some(k) = &query.keyword {
            criteria.push(json!({"field": "keyword", "value": k}));
        }
        if let Some(s) = &query.subject {
            criteria.push(json!({"field": "subject", "value": s}));
        }
        let body = json!({"other": {"srcdb": query.term}, "criteria": criteria});
        let text = self.post("search", body).await?;
        let (summaries, meetings) =
            parse::parse_search(&text, &self.config.school.id, &query.term)?;
        self.meetings().extend(meetings);
        Ok(summaries)
    }

    async fn bulk_access(&self) -> BulkAccess {
        http::robots_access(&self.client, &format!("{}api/", self.config.base_url)).await
    }

    async fn details(&self, course: &CourseSummary) -> Result<CourseDetail> {
        let body = json!({"key": course.key, "srcdb": course.term});
        let text = self.post("details", body).await?;
        let fields = parse::parse_details(&text)?;
        let meetings = self.meetings_for(course).await?;
        Ok(CourseDetail {
            summary: course.clone(),
            description: fields.description,
            meetings,
            url: None,
            extra: fields.extra,
        })
    }
}
