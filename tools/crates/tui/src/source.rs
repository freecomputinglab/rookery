//! Where ideas come from. The viewer asks a [`Source`] for the index and for
//! one full idea at a time, so a source can be a directory on disk or a site
//! over HTTP (`http.rs`). Local sources also hand a [`Loader`] to a background
//! thread that polls them for changes; either kind of thread answers the
//! viewer with [`Event`]s.

use crate::app::Detail;
use anyhow::{Context, Result};
use rookery_api::{API_DIR, Corpus, Idea, Index, Page, Summary, idea_path, index_path};
use std::collections::{BTreeMap, HashMap};
use std::path::{Path, PathBuf};
use std::sync::mpsc::{Receiver, channel};
use std::time::{Duration, SystemTime};

/// How often the refresh thread looks at a local source by default. One tick
/// of a loose directory re-reads every file, which is cheap at the size of a
/// course tree and keeps edits visible within a second.
pub const REFRESH_INTERVAL: Duration = Duration::from_secs(1);

/// What a background thread tells the viewer.
pub enum Event {
    /// A fresh full list, or why one could not be read.
    Load(Result<Load, String>),
    /// One page of a search host's answer to request `req`.
    Page {
        req: u64,
        result: Result<Page, String>,
    },
    Idea {
        name: String,
        detail: Detail,
    },
    /// A poll found nothing new.
    Checked(SystemTime),
    /// A search host's ideas changed; its current query needs asking again.
    Changed(SystemTime),
}

pub trait Source {
    fn index(&self) -> Result<Vec<Summary>>;
    fn idea(&self, name: &str) -> Result<Idea>;

    /// The file `name` was read from, for sources made of loose files.
    fn file_of(&self, _name: &str) -> Option<PathBuf> {
        None
    }

    /// Takes in a reload, so later reads see the new set of files.
    fn apply(&mut self, _load: &Load) {}

    /// Whether ideas are read in the background through
    /// [`Source::request_idea`], answered by an [`Event::Idea`], rather than
    /// by [`Source::idea`] on the spot.
    fn background(&self) -> bool {
        false
    }

    fn request_idea(&self, _name: &str) {}

    /// Whether the source answers searches itself, through
    /// [`Source::search`], instead of the viewer filtering the full list.
    fn searches(&self) -> bool {
        false
    }

    /// Asks for one page of `q`, answered by an [`Event::Page`] carrying `req`.
    fn search(&self, _req: u64, _q: &str, _offset: usize, _limit: usize) {}

    /// Asks for a poll now.
    fn reload(&self) {}
}

/// Counts of what a loose directory held besides ideas.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Stats {
    pub skipped: usize,
    pub duplicates: usize,
}

/// One successful (re)load of a local source.
#[derive(Debug, Clone)]
pub struct Load {
    pub summaries: Vec<Summary>,
    pub stats: Stats,
    pub loaded_at: SystemTime,
    /// Name to source file; empty for an export.
    pub files: HashMap<String, PathBuf>,
    /// Names whose idea changed since the previous load, or are new.
    pub changed: Vec<String>,
}

/// A directory of loose serialized ideas.
pub struct Dir {
    path: PathBuf,
    files: HashMap<String, PathBuf>,
}

impl Dir {
    pub fn new(path: impl Into<PathBuf>) -> Self {
        Self {
            path: path.into(),
            files: HashMap::new(),
        }
    }

    fn corpus(&self) -> Result<Corpus> {
        Corpus::load_dir(&self.path).with_context(|| format!("reading {}", self.path.display()))
    }
}

impl Source for Dir {
    fn index(&self) -> Result<Vec<Summary>> {
        Ok(self.corpus()?.summaries())
    }

    fn idea(&self, name: &str) -> Result<Idea> {
        let file = self
            .files
            .get(name)
            .with_context(|| format!("no file for {name}"))?;
        let text =
            std::fs::read_to_string(file).with_context(|| format!("reading {}", file.display()))?;
        serde_json::from_str(&text).with_context(|| format!("parsing {}", file.display()))
    }

    fn file_of(&self, name: &str) -> Option<PathBuf> {
        self.files.get(name).cloned()
    }

    fn apply(&mut self, load: &Load) {
        self.files = load.files.clone();
    }
}

/// Whether `path` is a loose directory rather than an export: a directory
/// with no `rookery/api/index.json` and no `index.json` of its own.
pub fn is_loose_dir(path: &Path) -> bool {
    path.is_dir()
        && !path.join(API_DIR).join("index.json").is_file()
        && !path.join("index.json").is_file()
}

/// Polls a local source. [`Loader::poll`] returns `None` when nothing changed
/// since the last call. A loose directory is re-read on every call: its files
/// carry no single stamp to watch.
pub enum Loader {
    Export {
        local: Local,
        modified: Option<SystemTime>,
        last: Vec<Summary>,
    },
    Dir {
        path: PathBuf,
        last: BTreeMap<String, Idea>,
    },
}

impl Loader {
    pub fn export(path: &Path) -> Self {
        Self::Export {
            local: Local::new(path),
            modified: None,
            last: Vec::new(),
        }
    }

    pub fn dir(path: &Path) -> Self {
        Self::Dir {
            path: path.to_path_buf(),
            last: BTreeMap::new(),
        }
    }

    pub fn poll(&mut self) -> Result<Option<Load>> {
        match self {
            Self::Export {
                local,
                modified,
                last,
            } => {
                let stamp = std::fs::metadata(local.dir().join(index_path()))
                    .and_then(|m| m.modified())
                    .ok();
                if stamp.is_some() && stamp == *modified {
                    return Ok(None);
                }
                let summaries = local.index()?;
                let changed = summaries
                    .iter()
                    .filter(|s| !last.contains(s))
                    .map(|s| s.name.clone())
                    .collect();
                *modified = stamp;
                *last = summaries.clone();
                Ok(Some(Load {
                    summaries,
                    stats: Stats::default(),
                    loaded_at: SystemTime::now(),
                    files: HashMap::new(),
                    changed,
                }))
            }
            Self::Dir { path, last } => {
                let corpus = Corpus::load_dir(path)
                    .with_context(|| format!("reading {}", path.display()))?;
                let now: BTreeMap<String, Idea> = corpus
                    .iter()
                    .map(|(i, _)| (i.name.clone(), i.clone()))
                    .collect();
                let changed: Vec<String> = now
                    .iter()
                    .filter(|(name, idea)| last.get(*name) != Some(idea))
                    .map(|(name, _)| name.clone())
                    .collect();
                let stats = Stats {
                    skipped: corpus.skipped(),
                    duplicates: corpus.duplicates(),
                };
                let files: HashMap<String, PathBuf> = corpus
                    .iter()
                    .map(|(i, p)| (i.name.clone(), p.to_path_buf()))
                    .collect();
                *last = now;
                Ok(Some(Load {
                    summaries: corpus.summaries(),
                    stats,
                    loaded_at: SystemTime::now(),
                    files,
                    changed,
                }))
            }
        }
    }
}

/// A static export on disk.
pub struct Local(PathBuf);

impl Local {
    /// `path` is a site build directory containing `rookery/api/`, or that
    /// `api` directory itself.
    pub fn new(path: impl Into<PathBuf>) -> Self {
        let path = path.into();
        let nested = path.join(API_DIR);
        Self(if nested.is_dir() { nested } else { path })
    }

    pub fn dir(&self) -> &std::path::Path {
        &self.0
    }

    fn read(&self, rel: &str) -> Result<String> {
        let file = self.0.join(rel);
        std::fs::read_to_string(&file).with_context(|| format!("reading {}", file.display()))
    }
}

impl Source for Local {
    fn index(&self) -> Result<Vec<Summary>> {
        let file = self.0.join(index_path());
        if !file.is_file() {
            anyhow::bail!(
                "no index.json at {}: point rookery-tui at a site built with \
                 `#show: rookery.with(export: true)`, or at its rookery/api/ directory",
                file.display()
            );
        }
        let index: Index = serde_json::from_str(&self.read(&index_path())?)
            .with_context(|| format!("parsing {}", file.display()))?;
        Ok(index.ideas)
    }

    fn idea(&self, name: &str) -> Result<Idea> {
        let rel = idea_path(name);
        serde_json::from_str(&self.read(&rel)?).with_context(|| format!("parsing {rel}"))
    }
}

/// Starts the thread that polls `loader` every `interval` and sends each
/// fresh load, or the error that stopped one, over the returned channel. An
/// error identical to the last one sent is not repeated.
pub fn spawn(mut loader: Loader, interval: Duration) -> std::io::Result<Receiver<Event>> {
    let (tx, rx) = channel();
    std::thread::Builder::new()
        .name("rookery-tui-refresh".into())
        .spawn(move || {
            let mut last_error: Option<String> = None;
            loop {
                let result = loader.poll().map_err(|e| format!("{e:#}")).transpose();
                if let Some(result) = result {
                    let repeated = matches!(
                        (&result, &last_error),
                        (Err(now), Some(before)) if now == before
                    );
                    last_error = result.as_ref().err().cloned();
                    if !repeated && tx.send(Event::Load(result)).is_err() {
                        break;
                    }
                }
                std::thread::sleep(interval);
            }
        })?;
    Ok(rx)
}

#[cfg(test)]
pub mod tests {
    use super::*;
    use std::cell::Cell;
    use std::rc::Rc;

    pub fn fixture_site() -> PathBuf {
        std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/site")
    }

    /// A [`Local`] that counts how many idea files it has read.
    pub struct Counting {
        pub inner: Local,
        pub reads: Rc<Cell<usize>>,
    }

    impl Source for Counting {
        fn index(&self) -> Result<Vec<Summary>> {
            self.inner.index()
        }
        fn idea(&self, name: &str) -> Result<Idea> {
            self.reads.set(self.reads.get() + 1);
            self.inner.idea(name)
        }
    }

    #[test]
    fn a_site_dir_and_its_api_dir_resolve_alike() {
        let site = Local::new(fixture_site());
        let api = Local::new(fixture_site().join("rookery/api"));
        assert_eq!(site.dir(), api.dir());
        assert_eq!(site.index().unwrap().len(), 6);
    }

    #[test]
    fn a_missing_index_names_the_export_flag() {
        let err = Local::new("/nonexistent").index().unwrap_err().to_string();
        assert!(err.contains("rookery.with(export: true)"), "{err}");
    }

    #[test]
    fn every_indexed_idea_reads() {
        let site = Local::new(fixture_site());
        for s in site.index().unwrap() {
            assert_eq!(site.idea(&s.name).unwrap().summary(), s);
        }
    }

    #[test]
    fn a_dir_loader_reports_changes_once_and_files_always() {
        let tree = Path::new(env!("CARGO_MANIFEST_DIR")).join("../api/tests/fixtures/tree");
        assert!(is_loose_dir(&tree));
        assert!(!is_loose_dir(&fixture_site()));
        let mut loader = Loader::dir(&tree);
        let first = loader.poll().unwrap().unwrap();
        assert_eq!(first.changed, ["csci-101", "csci-201"]);
        assert_eq!(
            first.stats,
            Stats {
                skipped: 1,
                duplicates: 1
            }
        );
        assert_eq!(first.files.len(), 2);
        let second = loader.poll().unwrap().unwrap();
        assert!(second.changed.is_empty());
    }

    #[test]
    fn an_export_loader_is_quiet_until_the_index_changes() {
        let mut loader = Loader::export(&fixture_site());
        assert!(loader.poll().unwrap().is_some());
        assert!(loader.poll().unwrap().is_none());
    }
}
