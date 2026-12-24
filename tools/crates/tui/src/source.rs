//! Where ideas come from. The viewer asks a [`Source`] for the index once and
//! for one full idea at a time, so a source can be a directory on disk or,
//! later, a server.

use anyhow::{Context, Result};
use rookery_api::{API_DIR, Idea, Index, Summary, idea_path, index_path};
use std::path::PathBuf;

pub trait Source {
    fn index(&self) -> Result<Vec<Summary>>;
    fn idea(&self, name: &str) -> Result<Idea>;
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

    #[cfg(test)]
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
}
