//! Bulk-imports a registrar term into course files, bit by bit.
//!
//! A run makes one cheap **listing pass** (one search per subject, or one for the whole term)
//! that saves a minimal file per section, marks sections that vanished from the listing as
//! withdrawn, then (at [`Depth::Details`]) a resumable, limitable, paced **details pass** that
//! fills description and meetings section by section. Every save goes through
//! [`Store::save`], whose merge keeps all hand edits.
//!
//! Before any listing request the run asks [`Registrar::bulk_access`] whether robots.txt
//! permits bulk access, and refuses unless it does or the operator recorded an override in
//! `<store root>/robots-overrides.json` (see [`load_overrides`]).

use std::collections::{HashMap, HashSet};
use std::path::{Path, PathBuf};
use std::time::Duration;

use chrono::{DateTime, Utc};
use rookery_courses_record::{CourseFile, Store, StoreError};
use rookery_courses_registrar::{
    BulkAccess, CourseDetail, CourseSummary, Query, Registrar, RegistrarError,
};
use serde::{Deserialize, Serialize};

/// File under the store root holding operator-recorded robots.txt overrides.
pub const OVERRIDES_FILE: &str = "robots-overrides.json";

/// How far a run goes.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Depth {
    /// Listing pass and withdrawals only; no details requests.
    Listing,
    /// Listing pass, withdrawals, then details section by section.
    Details,
}

#[derive(Debug, Clone)]
pub struct ScrapeOptions {
    /// Registrar term code to scrape.
    pub term: String,
    /// Subjects to list, e.g. `["MCC-GE"]`. Empty means the whole term in one search.
    pub subjects: Vec<String>,
    pub depth: Depth,
    /// Pause between details requests.
    pub delay: Duration,
    /// Details fetched more recently than this are skipped unless `refresh` is set.
    pub max_age: chrono::Duration,
    /// Refetch details even when fresh.
    pub refresh: bool,
    /// At most this many details requests (skipped sections do not count).
    pub limit: Option<usize>,
    /// Waits before each retry of a details request that failed with
    /// [`RegistrarError::Http`]. `Retry-After` is not honoured: `RegistrarError::Http` carries
    /// no status or headers.
    pub retry_backoff: Vec<Duration>,
}

impl Default for ScrapeOptions {
    fn default() -> Self {
        ScrapeOptions {
            term: String::new(),
            subjects: Vec::new(),
            depth: Depth::Details,
            delay: Duration::from_millis(250),
            max_age: chrono::Duration::days(7),
            refresh: false,
            limit: None,
            retry_backoff: vec![
                Duration::from_secs(2),
                Duration::from_secs(8),
                Duration::from_secs(30),
            ],
        }
    }
}

/// What a run did.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct ScrapeSummary {
    /// Distinct sections in the listing.
    pub listed: usize,
    /// Listing records saved.
    pub saved_listing: usize,
    /// Sections whose details were fetched and saved.
    pub detailed: usize,
    /// Sections whose details were still fresh.
    pub skipped_fresh: usize,
    /// Records newly marked withdrawn.
    pub withdrawn: usize,
    /// Withdrawn records that reappeared in the listing.
    pub restored: usize,
    /// `("<code> <section>", error)` for each section whose details failed.
    pub failed: Vec<(String, String)>,
    /// Set when the run proceeded only under a robots.txt override; the message says why.
    pub robots_override: Option<String>,
}

#[derive(Debug, thiserror::Error)]
pub enum ScrapeError {
    #[error("robots.txt for {school} {detail}; refusing to scrape")]
    RobotsDisallowed { school: String, detail: String },
    #[error("registrar blocked the request: {0}")]
    Blocked(String),
    #[error("the registrar listed no sections; nothing was changed")]
    EmptyListing,
    #[error("cannot read {}: {msg}", path.display())]
    Overrides { path: PathBuf, msg: String },
    #[error(transparent)]
    Registrar(RegistrarError),
    #[error(transparent)]
    Store(#[from] StoreError),
}

impl From<RegistrarError> for ScrapeError {
    fn from(e: RegistrarError) -> Self {
        match e {
            RegistrarError::Blocked { .. } => ScrapeError::Blocked(e.to_string()),
            other => ScrapeError::Registrar(other),
        }
    }
}

/// An operator's recorded decision to scrape a school despite its robots.txt.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct RobotsOverride {
    pub school: String,
    /// Why, e.g. "written permission from NYU Registrar on 2027-01-05".
    pub reason: String,
    pub decided_at: DateTime<Utc>,
}

/// Reads `<root>/robots-overrides.json`. A missing file means no overrides. The scraper never
/// writes this file; the operator creates it by hand.
pub fn load_overrides(root: &Path) -> Result<Vec<RobotsOverride>, ScrapeError> {
    let path = root.join(OVERRIDES_FILE);
    let text = match std::fs::read_to_string(&path) {
        Ok(t) => t,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => return Ok(Vec::new()),
        Err(e) => {
            return Err(ScrapeError::Overrides {
                path,
                msg: e.to_string(),
            });
        }
    };
    serde_json::from_str(&text).map_err(|e| ScrapeError::Overrides {
        path,
        msg: e.to_string(),
    })
}

/// Runs one scrape. Returns the summary of what was done even when the run stopped early;
/// the error, if any, says why it stopped. Store writes made before the error are kept.
pub async fn scrape(
    registrar: &dyn Registrar,
    store: &Store,
    opts: &ScrapeOptions,
    progress: &mut dyn FnMut(&str),
) -> (ScrapeSummary, Option<ScrapeError>) {
    let mut summary = ScrapeSummary::default();
    let err = run(registrar, store, opts, progress, &mut summary)
        .await
        .err();
    (summary, err)
}

async fn run(
    registrar: &dyn Registrar,
    store: &Store,
    opts: &ScrapeOptions,
    progress: &mut dyn FnMut(&str),
    summary: &mut ScrapeSummary,
) -> Result<(), ScrapeError> {
    let school = registrar.school().id.0;

    // robots.txt gate: before any listing request.
    let verdict = match registrar.bulk_access().await {
        BulkAccess::Allowed => None,
        BulkAccess::Disallowed { rule } => Some(format!("disallows bulk access ({rule})")),
        BulkAccess::Unknown { reason } => Some(format!("status unknown ({reason})")),
    };
    if let Some(verdict) = verdict {
        let overrides = load_overrides(store.root())?;
        match overrides.into_iter().find(|o| o.school == school) {
            Some(o) => {
                let msg = format!(
                    "robots.txt {verdict}; proceeding under override: {}",
                    o.reason
                );
                progress(&msg);
                summary.robots_override = Some(msg);
            }
            None => {
                return Err(ScrapeError::RobotsDisallowed {
                    school,
                    detail: verdict,
                });
            }
        }
    }

    // Term label: looked up only now, so a refused run sends no requests at all.
    let label: Option<String> = match registrar.terms().await {
        Ok(terms) => terms
            .into_iter()
            .find(|t| t.code == opts.term)
            .map(|t| t.label),
        Err(e) => {
            progress(&format!("could not look up the term label: {e}"));
            None
        }
    };
    let term_label = label.as_deref();

    // 1. Listing.
    let queries: Vec<Option<String>> = if opts.subjects.is_empty() {
        vec![None]
    } else {
        opts.subjects.iter().cloned().map(Some).collect()
    };
    let mut listing: Vec<CourseSummary> = Vec::new();
    let mut seen: HashSet<(String, String)> = HashSet::new();
    for subject in queries {
        let query = Query {
            term: opts.term.clone(),
            keyword: None,
            subject,
        };
        for s in registrar.search(&query).await? {
            if seen.insert((s.term.clone(), s.key.clone())) {
                listing.push(s);
            }
        }
    }
    if listing.is_empty() {
        return Err(ScrapeError::EmptyListing);
    }
    summary.listed = listing.len();

    let mut terms: HashSet<String> = listing.iter().map(|s| s.term.clone()).collect();
    terms.insert(opts.term.clone());
    let existing = existing_records(store, &school, &terms)?;

    let now = Utc::now();
    for s in &listing {
        if existing
            .get(&(s.term.clone(), s.key.clone()))
            .is_some_and(|(_, f)| f.withdrawn_at().is_some())
        {
            summary.restored += 1;
        }
        store.save(CourseFile::from_summary(s, term_label, now))?;
        summary.saved_listing += 1;
    }

    // 2. Withdrawals.
    let in_subject = |code: Option<&str>| {
        opts.subjects.is_empty()
            || code.is_some_and(|c| {
                opts.subjects
                    .iter()
                    .any(|sub| c.starts_with(&format!("{sub} ")))
            })
    };
    for ((term, key), (path, file)) in &existing {
        if file.withdrawn_at().is_some()
            || seen.contains(&(term.clone(), key.clone()))
            || !in_subject(file.course_code())
        {
            continue;
        }
        let mut file = file.clone();
        file.set_withdrawn_at(Some(now));
        file.data.updated_at = Some(now);
        store.write_to(path, &file)?;
        summary.withdrawn += 1;
    }

    if opts.depth == Depth::Listing {
        return Ok(());
    }

    // 3. Details.
    let total = listing.len();
    let mut requests = 0usize;
    for (i, s) in listing.iter().enumerate() {
        let label = match &s.section {
            Some(sec) => format!("{} {sec}", s.code),
            None => s.code.clone(),
        };
        let line = |status: &str| format!("[{}/{total}] {label}: {status}", i + 1);
        let fresh = existing
            .get(&(s.term.clone(), s.key.clone()))
            .and_then(|(_, f)| f.data.details_fetched_at)
            .is_some_and(|t| now - t < opts.max_age);
        if fresh && !opts.refresh {
            summary.skipped_fresh += 1;
            progress(&line("skipped"));
            continue;
        }
        if opts.limit.is_some_and(|l| requests >= l) {
            break;
        }
        if requests > 0 && !opts.delay.is_zero() {
            tokio::time::sleep(opts.delay).await;
        }
        requests += 1;
        match details_with_retry(registrar, s, &opts.retry_backoff).await {
            Ok(detail) => {
                store.save(CourseFile::from_detail(&detail, term_label, Utc::now()))?;
                summary.detailed += 1;
                progress(&line("detailed"));
            }
            Err(e @ RegistrarError::Blocked { .. }) => {
                progress(&line(&format!("failed: {e}")));
                return Err(e.into());
            }
            Err(e) => {
                progress(&line(&format!("failed: {e}")));
                summary.failed.push((label, e.to_string()));
            }
        }
    }
    Ok(())
}

/// Stored records keyed by `(course-term, course-registrar-key)`, with their paths.
type Existing = HashMap<(String, String), (PathBuf, CourseFile)>;

/// Stored records of `school` in `terms` that carry a registrar key, by `(term, key)`.
/// Unreadable files and records without a `course-term` are left alone, so they are never
/// withdrawn.
fn existing_records(
    store: &Store,
    school: &str,
    terms: &HashSet<String>,
) -> Result<Existing, ScrapeError> {
    let mut out = HashMap::new();
    for path in store.school_files(school)? {
        let Ok(f) = store.load(&path) else { continue };
        let Some(term) = f.term_code().map(str::to_owned) else {
            continue;
        };
        if f.school() != Some(school) || !terms.contains(&term) {
            continue;
        }
        let Some(key) = f
            .registrar_key()
            .filter(|k| !k.is_empty())
            .map(str::to_owned)
        else {
            continue;
        };
        out.insert((term, key), (path, f));
    }
    Ok(out)
}

async fn details_with_retry(
    registrar: &dyn Registrar,
    s: &CourseSummary,
    backoff: &[Duration],
) -> Result<CourseDetail, RegistrarError> {
    let mut waits = backoff.iter();
    loop {
        match registrar.details(s).await {
            Err(RegistrarError::Http(msg)) => match waits.next() {
                Some(w) => {
                    if !w.is_zero() {
                        tokio::time::sleep(*w).await;
                    }
                }
                None => return Err(RegistrarError::Http(msg)),
            },
            other => return other,
        }
    }
}
