//! Reads and writes course files under a root directory:
//! `<root>/<school>/<termCode>/<slug>.json`, or `<root>/<school>/_uncategorized/<slug>.json`
//! for a record with no term. Only `.json` files are written.

use std::path::{Path, PathBuf};

use chrono::Utc;

use crate::file::CourseFile;

const UNCATEGORIZED_DIR: &str = "_uncategorized";
const UNCATEGORIZED_TERM_DIR: &str = "_uncategorized-term";

#[derive(Debug, thiserror::Error)]
pub enum StoreError {
    #[error(transparent)]
    Io(#[from] std::io::Error),
    #[error("cannot parse {}: {msg}", path.display())]
    Parse { path: PathBuf, msg: String },
    #[error("cannot serialize: {0}")]
    Serialize(String),
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Store {
    root: PathBuf,
}

impl Store {
    pub fn new(root: impl Into<PathBuf>) -> Self {
        Store { root: root.into() }
    }

    pub fn root(&self) -> &Path {
        &self.root
    }

    pub fn path_for(&self, file: &CourseFile) -> PathBuf {
        self.root
            .join(path_component(&file.data.school))
            .join(term_dir_name(file.data.term_code.as_deref()))
            .join(format!("{}.json", path_component(&file.name)))
    }

    pub fn load(&self, path: impl AsRef<Path>) -> Result<CourseFile, StoreError> {
        let path = path.as_ref();
        let text = std::fs::read_to_string(path)?;
        serde_json::from_str(&text).map_err(|e| StoreError::Parse {
            path: path.to_path_buf(),
            msg: e.to_string(),
        })
    }

    /// Writes `new`, merging with the file already at its path: registrar-owned fields are
    /// replaced, `weeks`, `assignments` and `created` are kept from disk, `updatedAt` moves
    /// only when registrar content changed, and `withdrawnAt` is cleared.
    pub fn save(&self, new: CourseFile) -> Result<PathBuf, StoreError> {
        let path = self.path_for(&new);
        let mut file = if path.exists() {
            let mut existing = self.load(&path)?;
            existing.merge_from_registrar(new);
            existing
        } else {
            new
        };
        let on_disk = std::fs::read_to_string(&path)
            .ok()
            .and_then(|t| serde_json::from_str::<CourseFile>(&t).ok());
        file.data.updated_at = match on_disk {
            Some(old) if old.content() == file.content() => old.data.updated_at,
            _ => Some(Utc::now()),
        };
        let body = serde_json::to_string_pretty(&file)
            .map_err(|e| StoreError::Serialize(e.to_string()))?;
        write_atomic(&path, &body)?;
        Ok(path)
    }
}

/// The term directory for an optional `termCode`: `_uncategorized` for none, and
/// `_uncategorized-term` for a real code that would otherwise collide with it.
pub fn term_dir_name(term_code: Option<&str>) -> String {
    match term_code {
        None => UNCATEGORIZED_DIR.to_string(),
        Some(t) => match path_component(t) {
            c if c == UNCATEGORIZED_DIR => UNCATEGORIZED_TERM_DIR.to_string(),
            c => c,
        },
    }
}

/// One directory name from an untrusted field: ASCII alphanumerics, `-`, `_` and `.` are kept,
/// everything else becomes `-`. Empty, `.` and `..` become `_` so no component climbs out.
pub fn path_component(s: &str) -> String {
    let out: String = s
        .chars()
        .map(|c| {
            if c.is_ascii_alphanumeric() || matches!(c, '-' | '_' | '.') {
                c
            } else {
                '-'
            }
        })
        .collect();
    if out.is_empty() || out == "." || out == ".." {
        "_".to_string()
    } else {
        out
    }
}

/// Lowercases `s`, replacing each run of non-alphanumerics with one `-` and trimming the ends.
pub fn slugify(s: &str) -> String {
    let mut out = String::new();
    let mut pending_dash = false;
    for c in s.chars() {
        if c.is_alphanumeric() {
            if pending_dash && !out.is_empty() {
                out.push('-');
            }
            pending_dash = false;
            out.extend(c.to_lowercase());
        } else {
            pending_dash = true;
        }
    }
    out
}

fn write_atomic(path: &Path, contents: &str) -> Result<(), StoreError> {
    if let Some(parent) = path.parent() {
        std::fs::create_dir_all(parent)?;
    }
    let mut tmp = path.as_os_str().to_owned();
    tmp.push(".tmp");
    let tmp = PathBuf::from(tmp);
    std::fs::write(&tmp, format!("{contents}\n"))?;
    std::fs::rename(&tmp, path)?;
    Ok(())
}
