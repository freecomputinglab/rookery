use std::collections::{BTreeMap, HashSet};
use std::path::PathBuf;
use std::sync::Mutex;
use std::sync::atomic::{AtomicUsize, Ordering::SeqCst};
use std::time::Duration;

use rookery_courses_record::{CourseFile, Store, Week};
use rookery_courses_registrar::{
    BulkAccess, CourseDetail, CourseSummary, Query, Registrar, RegistrarError, Result, School,
    SchoolId, Term,
};
use rookery_courses_scrape::{Depth, ScrapeError, ScrapeOptions, ScrapeSummary, scrape};

const TERM: &str = "1274";

struct Double {
    listing: Mutex<Vec<CourseSummary>>,
    access: BulkAccess,
    http_fail: HashSet<String>,
    blocked: HashSet<String>,
    terms_calls: AtomicUsize,
    searches: AtomicUsize,
    details: AtomicUsize,
}

fn summary(code: &str, section: &str) -> CourseSummary {
    CourseSummary {
        school: SchoolId::from("test"),
        term: TERM.into(),
        key: format!("{code}-{section}"),
        code: code.into(),
        title: format!("Title of {code}"),
        section: Some(section.into()),
        instructors: vec![],
        meets: Some("MW 9a".into()),
        start_date: None,
        end_date: None,
    }
}

impl Double {
    fn new(listing: Vec<CourseSummary>) -> Self {
        Double {
            listing: Mutex::new(listing),
            access: BulkAccess::Allowed,
            http_fail: HashSet::new(),
            blocked: HashSet::new(),
            terms_calls: AtomicUsize::new(0),
            searches: AtomicUsize::new(0),
            details: AtomicUsize::new(0),
        }
    }

    fn standard() -> Self {
        Double::new(vec![
            summary("MCC-GE 2100", "001"),
            summary("MCC-GE 2100", "002"),
            summary("MCC-GE 3000", "001"),
            summary("HIST-GA 1000", "001"),
        ])
    }
}

#[async_trait::async_trait]
impl Registrar for Double {
    fn school(&self) -> School {
        School {
            id: SchoolId::from("test"),
            name: "Test".into(),
        }
    }
    async fn bulk_access(&self) -> BulkAccess {
        self.access.clone()
    }
    async fn terms(&self) -> Result<Vec<Term>> {
        self.terms_calls.fetch_add(1, SeqCst);
        Ok(vec![Term {
            code: TERM.into(),
            label: "Spring 2027".into(),
        }])
    }
    async fn search(&self, q: &Query) -> Result<Vec<CourseSummary>> {
        self.searches.fetch_add(1, SeqCst);
        Ok(self
            .listing
            .lock()
            .unwrap()
            .iter()
            .filter(|s| s.term == q.term)
            .filter(|s| {
                q.subject
                    .as_ref()
                    .is_none_or(|sub| s.code.starts_with(&format!("{sub} ")))
            })
            .cloned()
            .collect())
    }
    async fn details(&self, c: &CourseSummary) -> Result<CourseDetail> {
        self.details.fetch_add(1, SeqCst);
        if self.http_fail.contains(&c.key) {
            return Err(RegistrarError::Http("boom".into()));
        }
        if self.blocked.contains(&c.key) {
            return Err(RegistrarError::Blocked {
                school: SchoolId::from("test"),
                reason: "waf".into(),
            });
        }
        Ok(CourseDetail {
            summary: c.clone(),
            description: Some(format!("About {}", c.code)),
            meetings: vec![],
            url: None,
            extra: BTreeMap::new(),
        })
    }
}

struct Tmp(PathBuf);

impl Tmp {
    fn new(name: &str) -> Self {
        static N: AtomicUsize = AtomicUsize::new(0);
        let d = std::env::temp_dir().join(format!(
            "rookery-scrape-{name}-{}-{}",
            std::process::id(),
            N.fetch_add(1, SeqCst)
        ));
        let _ = std::fs::remove_dir_all(&d);
        std::fs::create_dir_all(&d).unwrap();
        Tmp(d)
    }
    fn store(&self) -> Store {
        Store::new(&self.0)
    }
}

impl Drop for Tmp {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

fn opts(depth: Depth) -> ScrapeOptions {
    ScrapeOptions {
        term: TERM.into(),
        depth,
        delay: Duration::ZERO,
        retry_backoff: vec![Duration::ZERO, Duration::ZERO],
        ..ScrapeOptions::default()
    }
}

async fn go(r: &Double, store: &Store, o: &ScrapeOptions) -> (ScrapeSummary, Option<ScrapeError>) {
    let mut lines = Vec::new();
    scrape(r, store, o, &mut |l| lines.push(l.to_owned())).await
}

fn records(store: &Store) -> Vec<(PathBuf, CourseFile)> {
    store
        .school_files("test")
        .unwrap()
        .into_iter()
        .map(|p| {
            let r = store.load(&p).unwrap();
            (p, r)
        })
        .collect()
}

fn by_key(store: &Store, key: &str) -> (PathBuf, CourseFile) {
    records(store)
        .into_iter()
        .find(|(_, r)| r.registrar_key() == Some(key))
        .unwrap_or_else(|| panic!("no record for {key}"))
}

#[tokio::test]
async fn listing_only_saves_minimal_records_without_details() {
    let t = Tmp::new("listing");
    let r = Double::standard();
    let (s, e) = go(&r, &t.store(), &opts(Depth::Listing)).await;
    assert!(e.is_none(), "{e:?}");
    assert_eq!(s.listed, 4);
    assert_eq!(s.saved_listing, 4);
    assert_eq!(r.terms_calls.load(SeqCst), 1);
    assert_eq!(r.details.load(SeqCst), 0);
    let recs = records(&t.store());
    assert_eq!(recs.len(), 4);
    for (_, rec) in recs {
        assert!(rec.data.description.is_none());
        assert!(rec.data.details_fetched_at.is_none());
        assert!(rec.data.fetched_at.is_some());
        assert_eq!(rec.term_label(), Some("Spring 2027"));
    }
}

#[tokio::test]
async fn details_fill_then_skip_fresh_then_refresh() {
    let t = Tmp::new("details");
    let r = Double::standard();
    let (s, e) = go(&r, &t.store(), &opts(Depth::Details)).await;
    assert!(e.is_none(), "{e:?}");
    assert_eq!(s.detailed, 4);
    assert_eq!(r.details.load(SeqCst), 4);
    let (_, rec) = by_key(&t.store(), "MCC-GE 2100-001");
    assert_eq!(rec.data.description.as_deref(), Some("About MCC-GE 2100"));
    assert!(rec.data.details_fetched_at.is_some());

    let (s, _) = go(&r, &t.store(), &opts(Depth::Details)).await;
    assert_eq!(s.skipped_fresh, 4);
    assert_eq!(s.detailed, 0);
    assert_eq!(r.details.load(SeqCst), 4);

    let mut o = opts(Depth::Details);
    o.refresh = true;
    let (s, _) = go(&r, &t.store(), &o).await;
    assert_eq!(s.detailed, 4);
    assert_eq!(r.details.load(SeqCst), 8);
}

#[tokio::test]
async fn limit_caps_details_requests() {
    let t = Tmp::new("limit");
    let r = Double::standard();
    let mut o = opts(Depth::Details);
    o.limit = Some(2);
    let (s, _) = go(&r, &t.store(), &o).await;
    assert_eq!(r.details.load(SeqCst), 2);
    assert_eq!(s.detailed, 2);
    // the next run resumes: two fresh, two fetched
    let (s, _) = go(&r, &t.store(), &o).await;
    assert_eq!(s.skipped_fresh, 2);
    assert_eq!(s.detailed, 2);
    assert_eq!(r.details.load(SeqCst), 4);
}

#[tokio::test]
async fn hand_added_week_survives_both_passes() {
    let t = Tmp::new("week");
    let store = t.store();
    let r = Double::standard();
    go(&r, &store, &opts(Depth::Listing)).await;
    let (path, mut rec) = by_key(&store, "MCC-GE 3000-001");
    let created = rec.created.clone();
    assert!(created.is_some());
    rec.data.weeks.push(Week {
        number: 1,
        date: None,
        topic: Some("Intro".into()),
        notes: None,
        readings: vec![],
    });
    store.write_to(&path, &rec).unwrap();

    go(&r, &store, &opts(Depth::Listing)).await;
    go(&r, &store, &opts(Depth::Details)).await;
    let (_, rec) = by_key(&store, "MCC-GE 3000-001");
    assert_eq!(rec.data.weeks.len(), 1);
    assert_eq!(rec.data.weeks[0].topic.as_deref(), Some("Intro"));
    assert!(rec.data.description.is_some());
    assert_eq!(rec.created, created);
}

#[tokio::test]
async fn dropped_key_is_withdrawn_and_restored() {
    let t = Tmp::new("withdraw");
    let store = t.store();
    let r = Double::standard();
    go(&r, &store, &opts(Depth::Listing)).await;

    let dropped = r.listing.lock().unwrap().remove(1);
    let existing_before: std::collections::HashMap<_, _> = records(&store)
        .iter()
        .map(|(_, f)| (f.registrar_key().unwrap().to_owned(), f.data.updated_at))
        .collect();
    let (s, e) = go(&r, &store, &opts(Depth::Listing)).await;
    assert!(e.is_none());
    assert_eq!(s.withdrawn, 1);
    let withdrawn = by_key(&store, &dropped.key).1;
    assert!(withdrawn.withdrawn_at().is_some());
    let before = existing_before[&dropped.key];
    assert!(withdrawn.data.updated_at > before);
    assert!(
        withdrawn.tags["course-withdrawn"]
            .as_ref()
            .and_then(|v| v.as_str())
            .is_some()
    );
    assert!(by_key(&store, "MCC-GE 2100-001").1.withdrawn_at().is_none());

    // already withdrawn: not counted twice
    let (s, _) = go(&r, &store, &opts(Depth::Listing)).await;
    assert_eq!(s.withdrawn, 0);

    r.listing.lock().unwrap().push(dropped.clone());
    let (s, _) = go(&r, &store, &opts(Depth::Listing)).await;
    assert_eq!(s.restored, 1);
    assert!(
        !by_key(&store, &dropped.key)
            .1
            .tags
            .contains_key("course-withdrawn")
    );
}

#[tokio::test]
async fn empty_listing_changes_nothing() {
    let t = Tmp::new("empty");
    let store = t.store();
    let r = Double::standard();
    go(&r, &store, &opts(Depth::Listing)).await;
    r.listing.lock().unwrap().clear();
    let (s, e) = go(&r, &store, &opts(Depth::Details)).await;
    assert!(matches!(e, Some(ScrapeError::EmptyListing)), "{e:?}");
    assert_eq!(s.withdrawn, 0);
    assert!(
        records(&store)
            .iter()
            .all(|(_, r)| r.withdrawn_at().is_none())
    );
}

#[tokio::test]
async fn http_error_is_retried_then_recorded() {
    let t = Tmp::new("http");
    let mut r = Double::standard();
    r.http_fail.insert("MCC-GE 2100-002".into());
    let (s, e) = go(&r, &t.store(), &opts(Depth::Details)).await;
    assert!(e.is_none(), "{e:?}");
    // 3 ok + 1 initial + 2 retries
    assert_eq!(r.details.load(SeqCst), 6);
    assert_eq!(s.detailed, 3);
    assert_eq!(s.failed.len(), 1);
    assert_eq!(s.failed[0].0, "MCC-GE 2100 002");
}

#[tokio::test]
async fn blocked_stops_the_run() {
    let t = Tmp::new("blocked");
    let mut r = Double::standard();
    r.blocked.insert("MCC-GE 3000-001".into());
    let (s, e) = go(&r, &t.store(), &opts(Depth::Details)).await;
    assert!(matches!(e, Some(ScrapeError::Blocked(_))), "{e:?}");
    assert_eq!(s.detailed, 2);
    assert_eq!(r.details.load(SeqCst), 3);
    assert!(
        by_key(&t.store(), "HIST-GA 1000-001")
            .1
            .data
            .description
            .is_none()
    );
}

#[tokio::test]
async fn subject_filter_withdraws_only_within_subject() {
    let t = Tmp::new("subject");
    let store = t.store();
    let r = Double::standard();
    go(&r, &store, &opts(Depth::Listing)).await;
    // drop one MCC section and the HIST one from the registrar
    r.listing
        .lock()
        .unwrap()
        .retain(|s| s.key != "MCC-GE 3000-001" && s.key != "HIST-GA 1000-001");
    let mut o = opts(Depth::Listing);
    o.subjects = vec!["MCC-GE".into()];
    let (s, e) = go(&r, &store, &o).await;
    assert!(e.is_none(), "{e:?}");
    assert_eq!(s.listed, 2);
    assert_eq!(s.withdrawn, 1);
    assert!(by_key(&store, "MCC-GE 3000-001").1.withdrawn_at().is_some());
    assert!(
        by_key(&store, "HIST-GA 1000-001")
            .1
            .withdrawn_at()
            .is_none()
    );
}

#[tokio::test]
async fn hand_entered_record_is_never_withdrawn() {
    let t = Tmp::new("hand");
    let store = t.store();
    let mut rec =
        CourseFile::from_summary(&summary("MCC-GE 9999", "001"), None, chrono::Utc::now());
    rec.set_str("course-registrar-key", None);
    let path = store.save(rec).unwrap();
    let r = Double::standard();
    let (s, _) = go(&r, &store, &opts(Depth::Listing)).await;
    assert_eq!(s.withdrawn, 0);
    assert!(store.load(&path).unwrap().withdrawn_at().is_none());
}

#[tokio::test]
async fn robots_disallowed_makes_no_requests() {
    let t = Tmp::new("robots");
    let mut r = Double::standard();
    r.access = BulkAccess::Disallowed {
        rule: "Disallow: /class-search/api".into(),
    };
    let (_, e) = go(&r, &t.store(), &opts(Depth::Details)).await;
    match e {
        Some(ScrapeError::RobotsDisallowed { school, detail }) => {
            assert_eq!(school, "test");
            assert!(detail.contains("Disallow: /class-search/api"), "{detail}");
        }
        other => panic!("expected RobotsDisallowed, got {other:?}"),
    }
    assert_eq!(r.terms_calls.load(SeqCst), 0);
    assert_eq!(r.searches.load(SeqCst), 0);
    assert_eq!(r.details.load(SeqCst), 0);
    assert!(records(&t.store()).is_empty());
}

#[tokio::test]
async fn robots_override_proceeds() {
    let t = Tmp::new("override");
    std::fs::write(
        t.0.join(rookery_courses_scrape::OVERRIDES_FILE),
        r#"[{"school":"test","reason":"permission granted","decidedAt":"2026-12-23T00:00:00Z"}]"#,
    )
    .unwrap();
    let mut r = Double::standard();
    r.access = BulkAccess::Disallowed {
        rule: "Disallow: /api".into(),
    };
    let mut lines = Vec::new();
    let (s, e) = scrape(&r, &t.store(), &opts(Depth::Listing), &mut |l| {
        lines.push(l.to_owned())
    })
    .await;
    assert!(e.is_none(), "{e:?}");
    assert_eq!(s.saved_listing, 4);
    let msg = s.robots_override.expect("override noted");
    assert!(
        msg.contains("proceeding under override: permission granted"),
        "{msg}"
    );
    assert!(lines.iter().any(|l| l == &msg));
}

#[tokio::test]
async fn robots_unknown_without_override_is_refused() {
    let t = Tmp::new("unknown");
    let mut r = Double::standard();
    r.access = BulkAccess::Unknown {
        reason: "robots.txt returned HTTP 503".into(),
    };
    let (_, e) = go(&r, &t.store(), &opts(Depth::Details)).await;
    assert!(
        matches!(e, Some(ScrapeError::RobotsDisallowed { .. })),
        "{e:?}"
    );
    assert_eq!(r.searches.load(SeqCst), 0);
}

#[tokio::test]
async fn termless_record_is_never_withdrawn() {
    let t = Tmp::new("termless");
    let store = t.store();
    let mut rec =
        CourseFile::from_summary(&summary("MCC-GE 9998", "001"), None, chrono::Utc::now());
    rec.set_term_code(None);
    let path = store.save(rec).unwrap();
    assert!(path.to_string_lossy().contains("_uncategorized"));
    let r = Double::standard();
    let (s, e) = go(&r, &store, &opts(Depth::Listing)).await;
    assert!(e.is_none(), "{e:?}");
    assert_eq!(s.withdrawn, 0);
    assert!(store.load(&path).unwrap().withdrawn_at().is_none());
}
