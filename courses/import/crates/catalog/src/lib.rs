//! Reads course descriptions from a CourseLeaf **catalog** (not the class-search API),
//! one subject page at a time. A school only supplies a [`CatalogConfig`].

pub mod parse;

use std::collections::BTreeMap;
use std::path::Path;

use chrono::{DateTime, Utc};
use rookery_courses_fose::http;
use rookery_courses_record::{CourseFile, CourseRecord, KIND_URI, SCHEMA_URI, SCHEMA_VERSION, slugify};
use rookery_courses_registrar::{BulkAccess, RegistrarError, Result, School, SchoolId, USER_AGENT};

/// Everything school-specific about a CourseLeaf catalog.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CatalogConfig {
    pub school: School,
    /// Catalog root URL, with a trailing slash: the origin plus an optional sub-path, e.g.
    /// `https://bulletins.nyu.edu/` or `https://example.edu/catalog/`. `subject_path` and
    /// `sitemap_path` are joined onto it.
    pub base_url: String,
    /// Subject page path under `base_url`, with a `{subject}` placeholder, e.g.
    /// `courses/{subject}/`.
    pub subject_path: String,
    /// Sitemap path under `base_url`, e.g. `sitemap.xml`.
    pub sitemap_path: String,
}

/// One course read from a catalog page.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CatalogCourse {
    /// The code as the source gives it, e.g. `MCC-UE 1`.
    pub code: String,
    pub title: String,
    pub description: Option<String>,
    pub url: String,
}

impl CatalogCourse {
    /// Builds a term-less course file from this catalog entry: code, name, description and
    /// page url. `registrarKey` stays unset, so the file is found by its code-derived path and
    /// re-saves merge into the same `_uncategorized` file.
    pub fn to_file(&self, school: &SchoolId, now: DateTime<Utc>) -> CourseFile {
        let tags = [
            "course".to_owned(),
            format!("school-{}", slugify(&school.0)),
        ]
        .into_iter()
        .map(|t| (t, None))
        .collect();
        CourseFile {
            schema: SCHEMA_URI.to_owned(),
            kinds: vec![KIND_URI.to_owned()],
            name: slugify(&format!("{}-{}", school.0, self.code)),
            title: format!("{} {}", self.code, self.title),
            tags,
            created: Some(now.format("%Y-%m-%dT%H:%M:%SZ").to_string()),
            data: CourseRecord {
                schema_version: SCHEMA_VERSION,
                school: school.0.clone(),
                term_code: None,
                term_label: None,
                registrar_key: None,
                course_code: Some(self.code.clone()),
                name: self.title.clone(),
                section: None,
                instructors: Vec::new(),
                description: self.description.clone(),
                url: Some(self.url.clone()),
                fetched_at: Some(now),
                details_fetched_at: None,
                withdrawn_at: None,
                updated_at: None,
                meetings: Vec::new(),
                registrar_extra: Default::default(),
                weeks: Vec::new(),
                assignments: Vec::new(),
            },
        }
    }
}

pub struct CatalogSource {
    config: CatalogConfig,
    client: reqwest::Client,
}

impl CatalogSource {
    pub fn new(config: CatalogConfig) -> Self {
        let client = reqwest::Client::builder()
            .user_agent(USER_AGENT)
            .build()
            .expect("HTTP client builds with default TLS settings");
        Self { config, client }
    }

    pub fn config(&self) -> &CatalogConfig {
        &self.config
    }

    pub fn subject_url(&self, subject: &str) -> String {
        format!(
            "{}{}",
            self.config.base_url,
            self.config.subject_path.replace("{subject}", subject)
        )
    }

    async fn get(&self, url: &str) -> Result<String> {
        let resp = self
            .client
            .get(url)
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

    /// Whether robots.txt lets the importer fetch `subject`'s page. A missing robots.txt means
    /// allowed; a bot challenge or any other failure means unknown.
    pub async fn access(&self, subject: &str) -> BulkAccess {
        http::robots_access(&self.client, &self.subject_url(subject)).await
    }

    /// Whether robots.txt lets the importer fetch the sitemap.
    pub async fn sitemap_access(&self) -> BulkAccess {
        http::robots_access(&self.client, &self.sitemap_url()).await
    }

    fn sitemap_url(&self) -> String {
        format!("{}{}", self.config.base_url, self.config.sitemap_path)
    }

    /// The sitemap's `lastmod` for `subject`'s page, if it lists one.
    pub async fn lastmod(&self, subject: &str) -> Result<Option<String>> {
        let xml = self.get(&self.sitemap_url()).await?;
        Ok(parse::sitemap_lastmod(&xml, &self.subject_url(subject)))
    }

    /// Fetches and parses `subject`'s page: one GET.
    pub async fn fetch_subject(&self, subject: &str) -> Result<Vec<CatalogCourse>> {
        let url = self.subject_url(subject);
        let html = self.get(&url).await?;
        parse::parse_subject_page(&html, &url)
    }
}

/// Whether to fetch a subject page: always with `refresh`, or when the sitemap's lastmod is
/// unknown or differs from the one stored after the last successful save.
pub fn should_fetch(stored: Option<&str>, current: Option<&str>, refresh: bool) -> bool {
    refresh || current.is_none() || stored != current
}

/// Whether the sitemap may be read for lastmod dates. `Err` carries the reason to print before
/// falling back to fetching the subject page without the shortcut.
pub fn use_sitemap(access: &BulkAccess) -> std::result::Result<(), String> {
    match access {
        BulkAccess::Allowed => Ok(()),
        BulkAccess::Disallowed { rule } => {
            Err(format!("robots.txt disallows the sitemap ({rule})"))
        }
        BulkAccess::Unknown { reason } => Err(format!("cannot confirm sitemap access ({reason})")),
    }
}

/// Reads the subject -> lastmod map at `path`; a missing or unreadable file is empty.
pub fn load_lastmods(path: &Path) -> BTreeMap<String, String> {
    std::fs::read_to_string(path)
        .ok()
        .and_then(|s| serde_json::from_str(&s).ok())
        .unwrap_or_default()
}

/// Records `lastmod` for `subject` at `path`, keeping the other subjects.
pub fn store_lastmod(path: &Path, subject: &str, lastmod: &str) -> std::io::Result<()> {
    let mut map = load_lastmods(path);
    map.insert(subject.to_owned(), lastmod.to_owned());
    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir)?;
    }
    let json = serde_json::to_string_pretty(&map).expect("string map serializes");
    std::fs::write(path, json + "\n")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sitemap_allowed_is_used() {
        assert_eq!(use_sitemap(&BulkAccess::Allowed), Ok(()));
    }

    #[test]
    fn sitemap_disallowed_names_the_rule() {
        let access = BulkAccess::Disallowed {
            rule: "Disallow: /sitemap.xml".to_owned(),
        };
        assert_eq!(
            use_sitemap(&access),
            Err("robots.txt disallows the sitemap (Disallow: /sitemap.xml)".to_owned())
        );
    }

    #[test]
    fn sitemap_unknown_names_the_reason() {
        let access = BulkAccess::Unknown {
            reason: "bot challenge".to_owned(),
        };
        assert_eq!(
            use_sitemap(&access),
            Err("cannot confirm sitemap access (bot challenge)".to_owned())
        );
    }
}
