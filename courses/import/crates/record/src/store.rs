//! Reads and writes course files under a root directory:
//! `<root>/<school>/<course-term>/<slug>.json`, or `<root>/<school>/_uncategorized/<slug>.json`
//! for a record with no term. Only `.json` files are written.

use std::io::Write;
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
            .join(path_component(file.school().unwrap_or_default()))
            .join(term_dir_name(file.term_code()))
            .join(format!("{}.json", path_component(&file.name)))
    }

    /// Reads the file at `path`; a version-1 file comes back upgraded, its facts in tags.
    pub fn load(&self, path: impl AsRef<Path>) -> Result<CourseFile, StoreError> {
        let path = path.as_ref();
        let text = std::fs::read_to_string(path)?;
        serde_json::from_str(&text).map_err(|e| StoreError::Parse {
            path: path.to_path_buf(),
            msg: e.to_string(),
        })
    }

    /// Every course file of `school`, sorted: the `.json` files one directory below
    /// `<root>/<school>`. Files directly under the school directory (such as `lastmod.json`)
    /// and everything under the root itself (such as `robots-overrides.json`) are not records
    /// and are skipped.
    pub fn school_files(&self, school: &str) -> Result<Vec<PathBuf>, StoreError> {
        let dir = self.root.join(path_component(school));
        let mut out = Vec::new();
        let terms = match std::fs::read_dir(&dir) {
            Ok(t) => t,
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => return Ok(out),
            Err(e) => return Err(e.into()),
        };
        for term in terms {
            let term = term?.path();
            if !term.is_dir() {
                continue;
            }
            for entry in std::fs::read_dir(&term)? {
                let path = entry?.path();
                if path.extension().is_some_and(|e| e == "json") {
                    out.push(path);
                }
            }
        }
        out.sort();
        Ok(out)
    }

    /// Writes `file` at `path` as it is, with no merge. For rewriting a file already read from
    /// that path.
    pub fn write_to(&self, path: &Path, file: &CourseFile) -> Result<(), StoreError> {
        let body =
            serde_json::to_string_pretty(file).map_err(|e| StoreError::Serialize(e.to_string()))?;
        write_atomic(path, &body)
    }

    /// The path `file` is saved to, with the file already there parsed (`None` when the path is
    /// free): `path_for`, or that stem suffixed `-2`, `-3`, ... when the file there belongs to a
    /// different registrar key. A record with no key, or an occupant with none, takes the plain
    /// path. A corrupt occupant is an error, so `save` never overwrites what it cannot read.
    fn resolve(&self, file: &CourseFile) -> Result<(PathBuf, Option<CourseFile>), StoreError> {
        let base = self.path_for(file);
        let key = file.registrar_key().filter(|k| !k.is_empty());
        let stem = base.file_stem().map(|s| s.to_string_lossy().into_owned());
        let mut path = base.clone();
        let mut n = 1;
        loop {
            // One read decides both questions: a file that vanished since a listing counts as free.
            let occupant = match self.load(&path) {
                Ok(occupant) => occupant,
                Err(StoreError::Io(e)) if e.kind() == std::io::ErrorKind::NotFound => {
                    return Ok((path, None));
                }
                Err(e) => return Err(e),
            };
            let owner = occupant.registrar_key().filter(|k| !k.is_empty());
            if key.is_none() || owner.is_none_or(|o| Some(o) == key) {
                return Ok((path, Some(occupant)));
            }
            n += 1;
            path = base.with_file_name(format!("{}-{n}.json", stem.as_deref().unwrap_or("_")));
        }
    }

    /// Writes `new`, merging with the file already at its path: registrar-owned fields are
    /// replaced, `weeks`, `assignments` and `created` are kept from disk, `updatedAt` moves
    /// only when registrar content changed, and `course-withdrawn` is cleared.
    pub fn save(&self, new: CourseFile) -> Result<PathBuf, StoreError> {
        let (path, on_disk) = self.resolve(&new)?;
        let old = on_disk.clone();
        let mut file = match on_disk {
            Some(mut existing) => {
                existing.merge_from_registrar(new);
                existing
            }
            None => new,
        };
        file.data.updated_at = match old {
            Some(old) if old.content() == file.content() => old.data.updated_at,
            _ => Some(Utc::now()),
        };
        let body = serde_json::to_string_pretty(&file)
            .map_err(|e| StoreError::Serialize(e.to_string()))?;
        write_atomic(&path, &body)?;
        Ok(path)
    }
}

/// The term directory for an optional `course-term`: `_uncategorized` for none, and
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
    let parent = path.parent().unwrap_or(Path::new("."));
    std::fs::create_dir_all(parent)?;
    let mut tmp = tempfile::NamedTempFile::new_in(parent)?;
    tmp.write_all(format!("{contents}\n").as_bytes())?;
    tmp.persist(path).map_err(|e| e.error)?;
    Ok(())
}
