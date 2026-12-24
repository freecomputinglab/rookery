//! The server's routes over one rookery. Every static API path under
//! `rookery/api/` is answered from an in-memory [`Snapshot`], read from a
//! site's export or synthesized from a directory of loose ideas, with an
//! `ETag` on every JSON body. `rookery/api/ideas` is the one route a static
//! host cannot serve: a search over the ideas. Anything else under a site
//! directory is served from disk.

use anyhow::{Context, Result, bail};
use axum::Router;
use axum::body::{Body, Bytes};
use axum::extract::{Query, State};
use axum::http::{HeaderMap, HeaderValue, StatusCode, Uri, header};
use axum::response::Response;
use axum::routing::get;
use rookery_api::{
    API_DIR, API_VERSION, CORE_SCHEMA_ID, Corpus, Idea, Index, Manifest, Page, SearchQuery,
    Summary, TagFile, idea_path, index_path, manifest_path, tag_path,
};
use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, RwLock};
use std::time::SystemTime;
use tower_http::services::ServeDir;

const DEFAULT_LIMIT: usize = 100;
const MAX_LIMIT: usize = 1000;
const CAPABILITIES: [&str; 4] = ["index", "idea", "tag", "search"];

/// What the server was pointed at.
#[derive(Debug, Clone)]
pub enum Root {
    /// A built site: a directory containing `rookery/api/index.json`.
    Site(PathBuf),
    /// A directory of loose serialized ideas.
    Loose(PathBuf),
}

impl Root {
    /// A directory with `rookery/api/index.json` is a site; one with an
    /// `index.json` of its own is an API directory, refused because its
    /// files could not be served at their contract paths; any other
    /// directory is loose ideas.
    pub fn detect(path: &Path) -> Result<Self> {
        if !path.is_dir() {
            bail!("{} is not a directory", path.display());
        }
        if path.join(API_DIR).join("index.json").is_file() {
            Ok(Self::Site(path.to_path_buf()))
        } else if path.join("index.json").is_file() {
            bail!(
                "{} is an API directory; pass the site root that contains {API_DIR}/",
                path.display()
            )
        } else {
            Ok(Self::Loose(path.to_path_buf()))
        }
    }

    /// The modification time of a site's `index.json`, which a rebuild
    /// rewrites; `None` for a loose directory, which has no single stamp.
    fn stamp(&self) -> Option<SystemTime> {
        match self {
            Self::Site(p) => std::fs::metadata(p.join(API_DIR).join("index.json"))
                .and_then(|m| m.modified())
                .ok(),
            Self::Loose(_) => None,
        }
    }
}

/// One load of the rookery: the ideas to search, and every static API file
/// keyed by its path under `rookery/api/`, in the contract's encoding.
pub struct Snapshot {
    corpus: Corpus,
    files: HashMap<String, Bytes>,
}

impl Snapshot {
    pub fn load(root: &Root) -> Result<Self> {
        match root {
            Root::Site(path) => {
                let corpus = Corpus::load_export(path)
                    .with_context(|| format!("reading the export in {}", path.display()))?;
                let api = path.join(API_DIR);
                let mut files = HashMap::new();
                read_tree(&api, &api, &mut files)?;
                let manifest = files
                    .get(&manifest_path())
                    .context("the export has no manifest.json")?;
                let manifest = with_search(manifest, &stamp_of(&files))?;
                files.insert(manifest_path(), manifest);
                Ok(Self { corpus, files })
            }
            Root::Loose(path) => {
                let corpus = Corpus::load_dir(path)
                    .with_context(|| format!("reading {}", path.display()))?;
                let files = synthesize(&corpus)?;
                Ok(Self { corpus, files })
            }
        }
    }

    pub fn len(&self) -> usize {
        self.corpus.len()
    }
}

/// The served rookery, swapped whole on reload.
pub struct AppState {
    root: Root,
    current: RwLock<Arc<Snapshot>>,
    stamp: Mutex<Option<SystemTime>>,
}

impl AppState {
    pub fn new(root: Root) -> Result<Arc<Self>> {
        let stamp = root.stamp();
        let snapshot = Snapshot::load(&root)?;
        Ok(Arc::new(Self {
            root,
            current: RwLock::new(Arc::new(snapshot)),
            stamp: Mutex::new(stamp),
        }))
    }

    pub fn root(&self) -> &Root {
        &self.root
    }

    pub fn snapshot(&self) -> Arc<Snapshot> {
        self.current
            .read()
            .unwrap_or_else(|e| e.into_inner())
            .clone()
    }

    /// Reloads a site whose `index.json` changed, or a loose directory
    /// always. Returns the new idea count, or `None` when nothing was
    /// reloaded. A failed load leaves the previous snapshot served.
    pub fn reload(&self) -> Result<Option<usize>> {
        let mut stamp = self.stamp.lock().unwrap_or_else(|e| e.into_inner());
        let now = self.root.stamp();
        if matches!(self.root, Root::Site(_)) && now == *stamp {
            return Ok(None);
        }
        let snapshot = Snapshot::load(&self.root)?;
        let count = snapshot.len();
        *self.current.write().unwrap_or_else(|e| e.into_inner()) = Arc::new(snapshot);
        *stamp = now;
        Ok(Some(count))
    }
}

pub fn router(state: Arc<AppState>) -> Router {
    let api = Router::new()
        .route("/rookery/api/{*rest}", get(api))
        .with_state(state.clone());
    match state.root() {
        Root::Site(path) => api.fallback_service(ServeDir::new(path)),
        Root::Loose(_) => api.fallback(not_found),
    }
}

async fn not_found(uri: Uri) -> Response {
    json(
        StatusCode::NOT_FOUND,
        error_body(&format!("not found: {}", uri.path())),
        &HeaderMap::new(),
    )
}

async fn api(State(state): State<Arc<AppState>>, uri: Uri, headers: HeaderMap) -> Response {
    let snapshot = state.snapshot();
    let rest = uri
        .path()
        .strip_prefix(&format!("/{API_DIR}/"))
        .unwrap_or_default();
    if rest == "ideas" {
        return match search(&snapshot, &uri) {
            Ok(body) => json(StatusCode::OK, body, &headers),
            Err(msg) => json(StatusCode::BAD_REQUEST, error_body(&msg), &headers),
        };
    }
    match normalize(rest).and_then(|key| snapshot.files.get(&key).cloned()) {
        Some(body) => json(StatusCode::OK, body, &headers),
        None => not_found(uri).await,
    }
}

fn search(snapshot: &Snapshot, uri: &Uri) -> Result<Bytes, String> {
    let Query(params) = Query::<HashMap<String, String>>::try_from_uri(uri)
        .map_err(|e| format!("bad query string: {e}"))?;
    let query = SearchQuery::parse(params.get("q").map_or("", String::as_str));
    let number = |key: &str, default: usize| match params.get(key) {
        None => Ok(default),
        Some(v) => v
            .parse::<usize>()
            .map_err(|_| format!("{key} must be a non-negative integer, got {v:?}")),
    };
    let limit = number("limit", DEFAULT_LIMIT)?.min(MAX_LIMIT);
    let offset = number("offset", 0)?;
    let full = match params.get("full").map(String::as_str) {
        None | Some("false") => false,
        Some("true") => true,
        Some(v) => return Err(format!("full must be true or false, got {v:?}")),
    };
    let hits: Vec<&Idea> = snapshot
        .corpus
        .iter()
        .map(|(idea, _)| idea)
        .filter(|idea| query.matches_idea(idea))
        .collect();
    let total = hits.len();
    let page = hits.into_iter().skip(offset).take(limit);
    let body = if full {
        serde_json::to_vec(&Page {
            api: API_VERSION,
            total,
            offset,
            limit,
            ideas: page.cloned().collect::<Vec<Idea>>(),
        })
    } else {
        serde_json::to_vec(&Page {
            api: API_VERSION,
            total,
            offset,
            limit,
            ideas: page.map(Idea::summary).collect::<Vec<Summary>>(),
        })
    };
    body.map(Bytes::from).map_err(|e| e.to_string())
}

fn error_body(msg: &str) -> Bytes {
    Bytes::from(serde_json::json!({ "error": msg }).to_string())
}

/// A JSON response with an `ETag` of its body; a 200 whose tag the client
/// already holds becomes a 304.
fn json(status: StatusCode, body: Bytes, headers: &HeaderMap) -> Response {
    let etag = format!("\"{:016x}\"", fnv1a(&body));
    let fresh = status == StatusCode::OK
        && headers
            .get_all(header::IF_NONE_MATCH)
            .iter()
            .filter_map(|v| v.to_str().ok())
            .flat_map(|v| v.split(','))
            .map(|t| t.trim().trim_start_matches("W/"))
            .any(|t| t == etag || t == "*");
    let builder = Response::builder()
        .header(
            header::ETAG,
            HeaderValue::from_str(&etag).expect("hex etag"),
        )
        .header(header::CACHE_CONTROL, "no-cache");
    let response = if fresh {
        builder.status(StatusCode::NOT_MODIFIED).body(Body::empty())
    } else {
        builder
            .status(status)
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body))
    };
    response.expect("static headers are valid")
}

/// 64-bit FNV-1a: stable across runs and builds, unlike `DefaultHasher`, so
/// a tag survives a server restart.
fn fnv1a(bytes: &[u8]) -> u64 {
    bytes.iter().fold(0xcbf2_9ce4_8422_2325, |h, b| {
        (h ^ u64::from(*b)).wrapping_mul(0x0000_0100_0000_01b3)
    })
}

/// The snapshot key for a raw request path under `rookery/api/`: each
/// segment percent-decoded once, which gives the file name the export wrote
/// (see `rookery_api::segment`). A static host does the same, so
/// `cafe%20notes.json` and a raw `cafe notes.json` both reach
/// `cafe notes.json`. A decoded `/` inside a segment is refused.
fn normalize(rest: &str) -> Option<String> {
    let parts: Option<Vec<String>> = rest
        .split('/')
        .map(|part| {
            String::from_utf8(percent_decode(part))
                .ok()
                .filter(|s| !s.contains('/'))
        })
        .collect();
    Some(parts?.join("/"))
}

fn percent_decode(s: &str) -> Vec<u8> {
    let bytes = s.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut i = 0;
    while i < bytes.len() {
        let hex = bytes
            .get(i + 1..i + 3)
            .and_then(|h| std::str::from_utf8(h).ok())
            .and_then(|h| u8::from_str_radix(h, 16).ok());
        match (bytes[i], hex) {
            (b'%', Some(b)) => {
                out.push(b);
                i += 3;
            }
            (b, _) => {
                out.push(b);
                i += 1;
            }
        }
    }
    out
}

fn read_tree(base: &Path, dir: &Path, out: &mut HashMap<String, Bytes>) -> Result<()> {
    for entry in std::fs::read_dir(dir).with_context(|| format!("reading {}", dir.display()))? {
        let path = entry?.path();
        if path.is_dir() {
            read_tree(base, &path, out)?;
        } else if path.is_file() {
            let rel = path.strip_prefix(base).expect("walked under base");
            let key: Vec<_> = rel.iter().map(|c| c.to_string_lossy()).collect();
            let body =
                std::fs::read(&path).with_context(|| format!("reading {}", path.display()))?;
            out.insert(key.join("/"), Bytes::from(body));
        }
    }
    Ok(())
}

/// FNV-1a over every `ideas/` file, in key order, each as its name, a NUL,
/// its bytes and a NUL: it changes whenever any idea's content or name does.
fn stamp_of(files: &HashMap<String, Bytes>) -> String {
    let mut keys: Vec<&String> = files.keys().filter(|k| k.starts_with("ideas/")).collect();
    keys.sort();
    let mut all = Vec::new();
    for key in keys {
        all.extend_from_slice(key.as_bytes());
        all.push(0);
        all.extend_from_slice(&files[key]);
        all.push(0);
    }
    format!("{:016x}", fnv1a(&all))
}

/// A site's manifest with `"search"` added to its capabilities and a `stamp`
/// over the idea files it serves.
fn with_search(manifest: &[u8], stamp: &str) -> Result<Bytes> {
    let mut value: serde_json::Value =
        serde_json::from_slice(manifest).context("parsing manifest.json")?;
    let object = value
        .as_object_mut()
        .context("manifest.json is not an object")?;
    let caps = object
        .entry("capabilities")
        .or_insert_with(|| serde_json::json!(["index", "idea", "tag"]));
    let caps = caps
        .as_array_mut()
        .context("manifest.json capabilities is not an array")?;
    if !caps.iter().any(|c| c == "search") {
        caps.push("search".into());
    }
    object.insert("stamp".into(), stamp.into());
    Ok(Bytes::from(serde_json::to_vec_pretty(&value)?))
}

/// The static API files a build would have exported for `corpus`. An idea's
/// file is its source file as written, so fields the API types do not know
/// survive.
fn synthesize(corpus: &Corpus) -> Result<HashMap<String, Bytes>> {
    let summaries = corpus.summaries();
    let mut files = HashMap::new();
    let mut kinds = BTreeSet::new();
    let mut tags: BTreeMap<String, Vec<Summary>> = BTreeMap::new();
    let mut schema = None;
    for (idea, path) in corpus.iter() {
        kinds.extend(idea.kinds.iter().cloned());
        schema = schema.or_else(|| idea.schema.clone());
        for tag in idea.tags.keys() {
            tags.entry(tag.clone()).or_default().push(idea.summary());
        }
        let body = match std::fs::read(path) {
            Ok(raw) => raw,
            Err(_) => serde_json::to_vec_pretty(idea)?,
        };
        files.insert(idea_path(&idea.name), Bytes::from(body));
    }
    let manifest = Manifest {
        api: API_VERSION,
        schema: schema.unwrap_or_else(|| CORE_SCHEMA_ID.to_string()),
        count: corpus.len(),
        kinds: kinds.into_iter().collect(),
        capabilities: CAPABILITIES.iter().map(|c| c.to_string()).collect(),
        stamp: Some(stamp_of(&files)),
    };
    files.insert(manifest_path(), pretty(&manifest)?);
    files.insert(
        index_path(),
        pretty(&Index {
            api: API_VERSION,
            count: summaries.len(),
            ideas: summaries,
        })?,
    );
    for (tag, ideas) in tags {
        let file = TagFile {
            api: API_VERSION,
            count: ideas.len(),
            tag: tag.clone(),
            ideas,
        };
        files.insert(tag_path(&tag), pretty(&file)?);
    }
    Ok(files)
}

fn pretty(value: &impl serde::Serialize) -> Result<Bytes> {
    Ok(Bytes::from(serde_json::to_vec_pretty(value)?))
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::body::to_bytes;
    use axum::http::Request;
    use serde_json::Value;
    use tower::ServiceExt;

    fn fixture(name: &str) -> PathBuf {
        Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("tests/fixtures")
            .join(name)
    }

    fn app(name: &str) -> Router {
        let root = Root::detect(&fixture(name)).unwrap();
        router(AppState::new(root).unwrap())
    }

    async fn get(app: Router, uri: &str) -> (StatusCode, HeaderMap, Bytes) {
        send(app, Request::get(uri).body(Body::empty()).unwrap()).await
    }

    async fn send(app: Router, req: Request<Body>) -> (StatusCode, HeaderMap, Bytes) {
        let res = app.oneshot(req).await.unwrap();
        let status = res.status();
        let headers = res.headers().clone();
        let body = to_bytes(res.into_body(), usize::MAX).await.unwrap();
        (status, headers, body)
    }

    fn value(body: &[u8]) -> Value {
        serde_json::from_slice(body).unwrap()
    }

    fn names(page: &Value) -> Vec<String> {
        page["ideas"]
            .as_array()
            .unwrap()
            .iter()
            .map(|i| i["name"].as_str().unwrap().to_string())
            .collect()
    }

    #[test]
    fn roots_are_told_apart() {
        assert!(matches!(
            Root::detect(&fixture("site")).unwrap(),
            Root::Site(_)
        ));
        assert!(matches!(
            Root::detect(&fixture("tree")).unwrap(),
            Root::Loose(_)
        ));
        assert!(Root::detect(&fixture("site/rookery/api")).is_err());
    }

    #[tokio::test]
    async fn a_site_manifest_adds_search_and_keeps_the_rest() {
        let (status, headers, body) = get(app("site"), "/rookery/api/manifest.json").await;
        assert_eq!(status, StatusCode::OK);
        assert!(headers.contains_key(header::ETAG));
        let m = value(&body);
        assert_eq!(m["capabilities"], serde_json::json!(CAPABILITIES));
        assert_eq!(m["count"], 6);
        assert_eq!(m["kinds"].as_array().unwrap().len(), 1);
    }

    #[tokio::test]
    async fn a_loose_manifest_reports_every_capability() {
        let (_, _, body) = get(app("tree"), "/rookery/api/manifest.json").await;
        let m = value(&body);
        assert_eq!(m["capabilities"], serde_json::json!(CAPABILITIES));
        assert_eq!(m["count"], 2);
        assert_eq!(m["schema"], CORE_SCHEMA_ID);
    }

    #[tokio::test]
    async fn a_tag_query_keeps_only_the_tagged_ideas() {
        let (status, _, body) = get(app("site"), "/rookery/api/ideas?q=%2Bschool-nyu").await;
        assert_eq!(status, StatusCode::OK);
        let page = value(&body);
        assert_eq!(page["total"], 2);
        assert_eq!(names(&page), ["computing-histories", "platform-studies"]);
        assert!(
            page["ideas"][0].get("body").is_none(),
            "summaries by default"
        );
    }

    #[tokio::test]
    async fn limit_and_offset_page_in_name_order() {
        let (_, _, all) = get(app("site"), "/rookery/api/ideas").await;
        let all = value(&all);
        assert_eq!(all["total"], 6);
        assert_eq!(all["limit"], DEFAULT_LIMIT);
        let (_, _, body) = get(app("site"), "/rookery/api/ideas?limit=1&offset=1").await;
        let page = value(&body);
        assert_eq!(page["total"], 6);
        assert_eq!(page["offset"], 1);
        assert_eq!(page["limit"], 1);
        assert_eq!(names(&page), [names(&all)[1].clone()]);
    }

    #[tokio::test]
    async fn a_large_limit_is_clamped_and_full_returns_ideas() {
        let (_, _, body) = get(
            app("tree"),
            "/rookery/api/ideas?limit=5000&full=true&q=bobst",
        )
        .await;
        let page = value(&body);
        assert_eq!(page["limit"], MAX_LIMIT);
        assert_eq!(names(&page), ["csci-101"]);
        assert_eq!(page["ideas"][0]["data"]["room"], "Bobst LL1");
    }

    #[tokio::test]
    async fn bad_parameters_are_a_json_400() {
        for uri in [
            "/rookery/api/ideas?limit=-1",
            "/rookery/api/ideas?offset=x",
            "/rookery/api/ideas?full=yes",
        ] {
            let (status, _, body) = get(app("site"), uri).await;
            assert_eq!(status, StatusCode::BAD_REQUEST, "{uri}");
            assert!(value(&body)["error"].is_string(), "{uri}");
        }
    }

    #[tokio::test]
    async fn editing_an_idea_body_changes_the_manifest_etag() {
        let dir = std::env::temp_dir().join(format!("rookery-stamp-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let target = dir.join("note.json");
        let write = |body: &str| {
            let idea =
                serde_json::json!({"name": "note", "title": "Note", "body": body, "tags": {}});
            std::fs::write(&target, idea.to_string()).unwrap();
        };
        write("first");
        let state = AppState::new(Root::detect(&dir).unwrap()).unwrap();
        let etag = |state: &Arc<AppState>| {
            let app = router(state.clone());
            async move {
                let (_, h, body) = get(app, "/rookery/api/manifest.json").await;
                (
                    h.get(header::ETAG).unwrap().clone(),
                    value(&body)["stamp"].clone(),
                )
            }
        };
        let (before, stamp) = etag(&state).await;
        assert!(stamp.is_string());
        let (again, _) = etag(&state).await;
        assert_eq!(before, again);
        write("second");
        state.reload().unwrap();
        let (after, _) = etag(&state).await;
        let _ = std::fs::remove_dir_all(&dir);
        assert_ne!(before, after);
    }

    #[tokio::test]
    async fn a_matching_if_none_match_is_a_304() {
        let uri = "/rookery/api/ideas?q=%2Bschool-nyu";
        let (_, headers, _) = get(app("site"), uri).await;
        let etag = headers.get(header::ETAG).unwrap().clone();
        let req = Request::get(uri)
            .header(header::IF_NONE_MATCH, etag)
            .body(Body::empty())
            .unwrap();
        let (status, _, body) = send(app("site"), req).await;
        assert_eq!(status, StatusCode::NOT_MODIFIED);
        assert!(body.is_empty());
        let req = Request::get(uri)
            .header(header::IF_NONE_MATCH, "\"other\"")
            .body(Body::empty())
            .unwrap();
        assert_eq!(send(app("site"), req).await.0, StatusCode::OK);
    }

    #[tokio::test]
    async fn a_loose_dir_serves_ideas_index_and_tags() {
        let (status, _, body) = get(app("tree"), "/rookery/api/ideas/csci-101.json").await;
        assert_eq!(status, StatusCode::OK);
        assert_eq!(
            value(&body)["title"],
            "Introduction to Computing",
            "the first file in path order"
        );
        let (_, _, body) = get(app("tree"), "/rookery/api/index.json").await;
        assert_eq!(value(&body)["count"], 2);
        let (_, _, body) = get(app("tree"), "/rookery/api/tags/school-nyu.json").await;
        let tag = value(&body);
        assert_eq!(tag["tag"], "school-nyu");
        assert_eq!(names(&tag), ["csci-101"]);
    }

    #[tokio::test]
    async fn a_name_with_a_space_is_fetched_by_the_url_a_static_host_needs() {
        let (status, _, body) = get(app("site"), "/rookery/api/ideas/cafe%20notes.json").await;
        assert_eq!(status, StatusCode::OK);
        assert_eq!(value(&body)["name"], "cafe notes");
        let (status, _, _) = get(app("site"), "/rookery/api/ideas/cafe%2520notes.json").await;
        assert_eq!(status, StatusCode::NOT_FOUND, "no double encoding");
    }

    #[tokio::test]
    async fn an_unknown_api_path_is_a_json_404() {
        for name in ["site", "tree"] {
            let (status, _, body) = get(app(name), "/rookery/api/ideas/nope.json").await;
            assert_eq!(status, StatusCode::NOT_FOUND);
            assert!(value(&body)["error"].is_string());
        }
    }

    #[test]
    fn normalize_decodes_each_segment_once() {
        assert_eq!(normalize("ideas/a%20b.json").unwrap(), "ideas/a b.json");
        assert_eq!(normalize("ideas/a b.json").unwrap(), "ideas/a b.json");
        assert_eq!(normalize("ideas/%c3%a9.json").unwrap(), "ideas/é.json");
        assert_eq!(normalize("tags/a~2Fb.json").unwrap(), "tags/a~2Fb.json");
        assert_eq!(normalize("tags/a%252Fb.json").unwrap(), "tags/a%2Fb.json");
        assert_eq!(normalize("ideas%2Fa.json"), None);
    }

    #[test]
    fn a_site_reloads_only_when_its_index_changes() {
        let state = AppState::new(Root::detect(&fixture("site")).unwrap()).unwrap();
        assert_eq!(state.reload().unwrap(), None);
        let loose = AppState::new(Root::detect(&fixture("tree")).unwrap()).unwrap();
        assert_eq!(loose.reload().unwrap(), Some(2));
    }
}
