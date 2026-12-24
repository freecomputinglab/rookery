//! A set of ideas read from local files: either a static export's
//! `ideas/*.json`, or a directory tree of loose serialized ideas such as the
//! course importer's output. Both end up as the same name-keyed set, so a
//! viewer or server treats them alike.

use crate::{API_DIR, Idea, Summary};
use serde_json::Value;
use std::collections::BTreeMap;
use std::io;
use std::path::{Path, PathBuf};

/// Files the course importer writes beside its idea records. They are not
/// ideas and are not worth counting as skipped.
const SIDECARS: [&str; 3] = [
    "robots-overrides.json",
    "lastmod.json",
    "subscriptions.json",
];

/// Ideas keyed by name, each with the file it came from.
#[derive(Debug, Clone, Default)]
pub struct Corpus {
    ideas: BTreeMap<String, (Idea, PathBuf)>,
    skipped: usize,
    duplicates: usize,
}

impl Corpus {
    /// Reads every `*.json` under `path`, recursively, in path order. A file
    /// holding one idea (an object with a string `name` and an object
    /// `tags`) contributes it; any other `*.json` counts as skipped, except
    /// the importer's sidecar files. Of several ideas with one name the first
    /// in path order stays and the rest count as duplicates. `target/`,
    /// hidden directories and symlinked directories are not entered.
    pub fn load_dir(path: &Path) -> io::Result<Self> {
        let mut files = Vec::new();
        collect_json(path, &mut files)?;
        files.sort();
        let mut corpus = Self::default();
        for file in files {
            corpus.add(file);
        }
        Ok(corpus)
    }

    /// Reads every `rookery/api/ideas/*.json` of a static export. `path` is a
    /// site build directory or its `rookery/api` directory.
    pub fn load_export(path: &Path) -> io::Result<Self> {
        let nested = path.join(API_DIR);
        let api = if nested.is_dir() {
            nested
        } else {
            path.to_path_buf()
        };
        let dir = api.join("ideas");
        let mut files = Vec::new();
        for entry in std::fs::read_dir(&dir)? {
            let file = entry?.path();
            if file.extension().is_some_and(|e| e == "json") {
                files.push(file);
            }
        }
        files.sort();
        let mut corpus = Self::default();
        for file in files {
            corpus.add(file);
        }
        Ok(corpus)
    }

    fn add(&mut self, file: PathBuf) {
        let sidecar = file
            .file_name()
            .and_then(|n| n.to_str())
            .is_some_and(|n| SIDECARS.contains(&n));
        if sidecar {
            return;
        }
        match read_idea(&file) {
            Some(idea) if self.ideas.contains_key(&idea.name) => {
                self.duplicates += 1;
            }
            Some(idea) => {
                self.ideas.insert(idea.name.clone(), (idea, file));
            }
            None => self.skipped += 1,
        }
    }

    pub fn len(&self) -> usize {
        self.ideas.len()
    }

    pub fn is_empty(&self) -> bool {
        self.ideas.is_empty()
    }

    /// Files that were not a single idea (malformed, or another shape).
    pub fn skipped(&self) -> usize {
        self.skipped
    }

    /// Ideas dropped because an earlier file already held their name.
    pub fn duplicates(&self) -> usize {
        self.duplicates
    }

    /// Every idea's listing form, sorted by name.
    pub fn summaries(&self) -> Vec<Summary> {
        self.ideas
            .values()
            .map(|(idea, _)| idea.summary())
            .collect()
    }

    pub fn idea(&self, name: &str) -> Option<&Idea> {
        self.ideas.get(name).map(|(idea, _)| idea)
    }

    /// The file `name` was read from.
    pub fn path(&self, name: &str) -> Option<&Path> {
        self.ideas.get(name).map(|(_, path)| path.as_path())
    }

    /// Every idea with its source file, by name.
    pub fn iter(&self) -> impl Iterator<Item = (&Idea, &Path)> {
        self.ideas
            .values()
            .map(|(idea, path)| (idea, path.as_path()))
    }
}

fn read_idea(file: &Path) -> Option<Idea> {
    let value: Value = serde_json::from_str(&std::fs::read_to_string(file).ok()?).ok()?;
    let object = value.as_object()?;
    if !object.get("name")?.is_string() || !object.get("tags")?.is_object() {
        return None;
    }
    serde_json::from_value(value).ok()
}

fn collect_json(dir: &Path, out: &mut Vec<PathBuf>) -> io::Result<()> {
    for entry in std::fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        let kind = entry.file_type()?;
        if kind.is_dir() {
            let name = entry.file_name();
            let name = name.to_string_lossy();
            if name == "target" || name.starts_with('.') {
                continue;
            }
            // A directory that vanishes or cannot be read mid-walk is not
            // worth failing the whole load for; only the root is checked.
            let _ = collect_json(&path, out);
        } else if (kind.is_file() || (kind.is_symlink() && path.is_file()))
            && path.extension().is_some_and(|e| e == "json")
        {
            out.push(path);
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tree() -> PathBuf {
        Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/tree")
    }

    #[test]
    fn a_tree_loads_ideas_in_name_order_and_counts_the_rest() {
        let c = Corpus::load_dir(&tree()).unwrap();
        let names: Vec<_> = c.summaries().into_iter().map(|s| s.name).collect();
        assert_eq!(names, ["csci-101", "csci-201"]);
        assert_eq!(c.skipped(), 1, "the malformed file; lastmod.json is silent");
        assert_eq!(c.duplicates(), 1);
    }

    #[test]
    fn the_first_duplicate_in_path_order_wins() {
        let c = Corpus::load_dir(&tree()).unwrap();
        let path = c.path("csci-101").unwrap();
        assert!(path.ends_with("nyu/2026-fall/csci-101.json"), "{path:?}");
        assert_eq!(
            c.idea("csci-101").unwrap().title.as_deref(),
            Some("Introduction to Computing")
        );
    }

    #[test]
    fn hidden_dirs_are_not_entered() {
        let c = Corpus::load_dir(&tree()).unwrap();
        assert!(c.idea("ghost").is_none());
    }

    #[test]
    fn a_missing_dir_is_an_error() {
        assert!(Corpus::load_dir(Path::new("/nonexistent/rookery")).is_err());
    }

    #[test]
    fn an_export_loads_its_ideas() {
        let site = Path::new(env!("CARGO_MANIFEST_DIR")).join("../tui/tests/fixtures/site");
        let c = Corpus::load_export(&site).unwrap();
        assert_eq!(c.len(), 6);
        assert_eq!(c.skipped(), 0);
    }
}
