//! The rookery JSON API, version 1: the files `#show: rookery.with(export:
//! true)` writes under a site's `rookery/api/`, their path encoding, and the
//! `bd watch` search grammar over them. `packages/core/0.2.1/readme.md`, section "JSON
//! API", is the contract; these types follow it.
//!
//! Every type ignores fields it does not know, so a newer export still reads.

mod corpus;
mod search;

pub use corpus::Corpus;
pub use search::SearchQuery;

use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::collections::BTreeMap;

/// The API version these types read.
pub const API_VERSION: u32 = 1;

/// The core schema an idea declares when its manifest names none.
pub const CORE_SCHEMA_ID: &str = "https://tangled.org/fcl.ohrg.org/rookery/core/0.2.1/schema.json";

/// `rookery/api/manifest.json`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Manifest {
    pub api: u32,
    pub schema: String,
    pub count: usize,
    #[serde(default)]
    pub kinds: Vec<String>,
    #[serde(default)]
    pub capabilities: Vec<String>,
    /// A hash over every idea file, set by a server; a static export omits
    /// it. It changes whenever any idea's content does.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub stamp: Option<String>,
}

/// `rookery/api/index.json`: every idea's summary, sorted by name.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Index {
    pub api: u32,
    pub count: usize,
    pub ideas: Vec<Summary>,
}

/// `rookery/api/tags/<tag>.json`: the summaries of every idea carrying `tag`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct TagFile {
    pub api: u32,
    pub tag: String,
    pub count: usize,
    pub ideas: Vec<Summary>,
}

/// A server's search response. `T` is [`Summary`], or [`Idea`] with `full=true`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Page<T = Summary> {
    pub api: u32,
    pub total: usize,
    pub offset: usize,
    pub limit: usize,
    pub ideas: Vec<T>,
}

/// The listing form of an idea: no tag values, relations, body or data.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Summary {
    pub name: String,
    #[serde(default)]
    pub title: Option<String>,
    /// Tag names, sorted.
    #[serde(default)]
    pub tags: Vec<String>,
    #[serde(default)]
    pub kinds: Vec<String>,
    #[serde(default)]
    pub created: Option<String>,
    /// Relative to the site root.
    #[serde(default)]
    pub href: Option<String>,
    /// Fields this struct does not name, kept so a round trip loses nothing.
    #[serde(flatten)]
    pub extra: serde_json::Map<String, Value>,
}

/// `rookery/api/ideas/<name>.json`: one full idea, as core's `idea-event`
/// writes it.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Idea {
    #[serde(rename = "$schema", default, skip_serializing_if = "Option::is_none")]
    pub schema: Option<String>,
    pub name: String,
    #[serde(default)]
    pub title: Option<String>,
    /// Tag name to value; `null` for a plain tag.
    #[serde(default)]
    pub tags: BTreeMap<String, Value>,
    #[serde(default)]
    pub created: Option<String>,
    #[serde(default)]
    pub from: Vec<String>,
    #[serde(default)]
    pub descends: Vec<String>,
    /// Relative to the site root.
    #[serde(default)]
    pub href: Option<String>,
    #[serde(default)]
    pub body: Option<String>,
    #[serde(default)]
    pub data: Option<Value>,
    #[serde(default)]
    pub kinds: Vec<String>,
    /// Fields this struct does not name, kept so a round trip loses nothing.
    #[serde(flatten)]
    pub extra: serde_json::Map<String, Value>,
}

impl Idea {
    /// The idea as `index.json` lists it.
    pub fn summary(&self) -> Summary {
        Summary {
            name: self.name.clone(),
            title: self.title.clone(),
            tags: self.tags.keys().cloned().collect(),
            kinds: self.kinds.clone(),
            created: self.created.clone(),
            href: self.href.clone(),
            extra: serde_json::Map::new(),
        }
    }
}

/// One path segment made from an idea or tag name, written to disk as-is:
/// every character stays except ASCII controls, DEL and
/// `/ \ : * ? " < > | % ~`, each of which becomes `~XX` in uppercase hex.
/// `~` is escaped too, so no two names share a file (case aside). Core's
/// `_api-segment` in `src/serial.typ` applies the same rule.
pub fn segment(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for c in s.chars() {
        if c.is_ascii_control() || "/\\:*?\"<>|%~".contains(c) {
            out.push_str(&format!("~{:02X}", c as u32));
        } else {
            out.push(c);
        }
    }
    out
}

/// The API directory relative to the site root.
pub const API_DIR: &str = "rookery/api";

/// `manifest.json`, relative to [`API_DIR`].
pub fn manifest_path() -> String {
    "manifest.json".to_string()
}

/// `index.json`, relative to [`API_DIR`].
pub fn index_path() -> String {
    "index.json".to_string()
}

/// `ideas/<segment>.json`, relative to [`API_DIR`].
pub fn idea_path(name: &str) -> String {
    format!("ideas/{}.json", segment(name))
}

/// `tags/<segment>.json`, relative to [`API_DIR`].
pub fn tag_path(tag: &str) -> String {
    format!("tags/{}.json", segment(tag))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn idea_keeps_unknown_fields_through_a_round_trip() {
        let src = serde_json::json!({
            "name": "n", "title": null, "tags": {}, "created": null,
            "from": [], "descends": [], "href": null, "body": null,
            "data": null, "kinds": [], "future": {"a": 1}
        });
        let idea: Idea = serde_json::from_value(src).unwrap();
        let out = serde_json::to_value(&idea).unwrap();
        assert_eq!(out["future"], serde_json::json!({"a": 1}));
    }

    #[test]
    fn segment_keeps_the_safe_set() {
        assert_eq!(segment("Az09._-"), "Az09._-");
    }

    #[test]
    fn segment_escapes_the_unsafe_set() {
        assert_eq!(segment("a b/c"), "a b~2Fc");
        assert_eq!(segment("cafe notes"), "cafe notes");
        assert_eq!(
            segment("a~b%c\\d:e*f?g\"h<i>j|k"),
            "a~7Eb~25c~5Cd~3Ae~2Af~3Fg~22h~3Ci~3Ej~7Ck"
        );
        assert_eq!(segment("a\u{0}b\u{7f}"), "a~00b~7F");
        assert_ne!(segment("a/b"), segment("a~2Fb"));
    }

    #[test]
    fn segment_keeps_non_ascii_text() {
        assert_eq!(segment("é"), "é");
    }

    #[test]
    fn paths_encode_their_segment() {
        assert_eq!(index_path(), "index.json");
        assert_eq!(idea_path("a b"), "ideas/a b.json");
        assert_eq!(tag_path("school-nyu"), "tags/school-nyu.json");
    }

    #[test]
    fn an_idea_reads_with_unknown_fields_and_summarises() {
        let idea: Idea = serde_json::from_str(
            r#"{"$schema": "s", "name": "n", "title": "T", "tags": {"b": null, "a": 1},
                "created": "2026-01-02", "from": [], "descends": [], "href": "n.html",
                "body": null, "data": null, "kinds": ["k"], "future": true}"#,
        )
        .unwrap();
        let s = idea.summary();
        assert_eq!(s.tags, ["a", "b"]);
        assert_eq!(s.kinds, ["k"]);
        assert_eq!(s.href.as_deref(), Some("n.html"));
    }
}
