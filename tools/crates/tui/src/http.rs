//! Reading a site's JSON API over HTTP. A host that advertises `"search"`
//! answers each query with one page of summaries; any other host is static,
//! so its `index.json` is read whole and filtered locally. Full ideas are
//! fetched one at a time when the details pane asks for them, and a worker
//! thread does every request so the screen never waits on the network.

use crate::source::{Event, Load, Source, Stats};
use anyhow::{Context, Result, bail};
use reqwest::Url;
use reqwest::header::{ETAG, IF_MODIFIED_SINCE, IF_NONE_MATCH, LAST_MODIFIED};
use rookery_api::{API_DIR, Idea, Index, Manifest, Page, Summary, index_path, manifest_path};
use std::io::Read;
use std::sync::mpsc::{Receiver, RecvTimeoutError, Sender, channel};
use std::time::{Duration, Instant, SystemTime};

/// The largest body read from any URL.
pub const MAX_BODY: usize = 10 * 1024 * 1024;

/// Summaries asked of a search host per request.
pub const PAGE_SIZE: usize = 200;

/// The server's own ceiling on `limit`.
const MAX_LIMIT: usize = 1000;

/// The product token is also the name looked up in `robots.txt`.
const AGENT: &str = "rookery-tui";
const USER_AGENT: &str = concat!("rookery-tui/", env!("CARGO_PKG_VERSION"));
const TIMEOUT: Duration = Duration::from_secs(30);

/// What a previous response said about its body, sent back so an unchanged
/// body comes back as a 304.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Validators {
    pub etag: Option<String>,
    pub last_modified: Option<String>,
}

#[derive(Debug, Clone)]
pub struct Response {
    pub status: u16,
    /// At most [`MAX_BODY`] + 1 bytes, so an oversize body is detectable.
    pub body: Vec<u8>,
    pub validators: Validators,
}

/// One GET. The tests answer it from memory.
pub trait Fetch: Send {
    fn get(&self, url: &Url, since: &Validators) -> Result<Response>;
}

/// [`Fetch`] over the network.
pub struct Reqwest(reqwest::blocking::Client);

impl Reqwest {
    pub fn new() -> Result<Self> {
        let client = reqwest::blocking::Client::builder()
            .user_agent(USER_AGENT)
            .timeout(TIMEOUT)
            .build()
            .context("building the HTTP client")?;
        Ok(Self(client))
    }
}

impl Fetch for Reqwest {
    fn get(&self, url: &Url, since: &Validators) -> Result<Response> {
        let mut request = self.0.get(url.clone());
        if let Some(etag) = &since.etag {
            request = request.header(IF_NONE_MATCH, etag);
        }
        if let Some(date) = &since.last_modified {
            request = request.header(IF_MODIFIED_SINCE, date);
        }
        let response = request.send().with_context(|| format!("GET {url}"))?;
        let header = |name| {
            response
                .headers()
                .get(name)
                .and_then(|v| v.to_str().ok())
                .map(str::to_owned)
        };
        let validators = Validators {
            etag: header(ETAG),
            last_modified: header(LAST_MODIFIED),
        };
        let status = response.status().as_u16();
        let mut body = Vec::new();
        response
            .take(MAX_BODY as u64 + 1)
            .read_to_end(&mut body)
            .with_context(|| format!("reading {url}"))?;
        Ok(Response {
            status,
            body,
            validators,
        })
    }
}

/// Whether `arg` names a site over HTTP rather than a path on disk.
pub fn is_url(arg: &str) -> bool {
    arg.starts_with("http://") || arg.starts_with("https://")
}

/// The API directory of the site `arg` names: a site base, or a URL already
/// ending in `rookery/api/` or `rookery/api/manifest.json`. Always ends in `/`.
pub fn api_base(arg: &str) -> Result<Url> {
    let mut url = Url::parse(arg).with_context(|| format!("not a URL: {arg}"))?;
    if !matches!(url.scheme(), "http" | "https") {
        bail!("{arg}: only http and https URLs are read");
    }
    url.set_query(None);
    url.set_fragment(None);
    let mut path = url.path().to_string();
    if let Some(dir) = path.strip_suffix(&manifest_path()) {
        path = dir.to_string();
    }
    if !path.ends_with('/') {
        path.push('/');
    }
    let api = format!("{API_DIR}/");
    if !path.ends_with(&api) {
        path.push_str(&api);
    }
    url.set_path(&path);
    Ok(url)
}

/// Percent-encodes everything but RFC 3986's unreserved characters, once:
/// the server and a static host each decode a segment exactly once.
fn encode(segment: &str) -> String {
    let mut out = String::with_capacity(segment.len());
    for b in segment.bytes() {
        if b.is_ascii_alphanumeric() || b"-._~".contains(&b) {
            out.push(char::from(b));
        } else {
            out.push_str(&format!("%{b:02X}"));
        }
    }
    out
}

/// Whether the host is this machine, where polling costs nothing.
pub fn is_loopback(url: &Url) -> bool {
    let Some(host) = url.host_str() else {
        return false;
    };
    let bare = host.trim_start_matches('[').trim_end_matches(']');
    host.eq_ignore_ascii_case("localhost")
        || bare
            .parse::<std::net::IpAddr>()
            .is_ok_and(|ip| ip.is_loopback())
}

/// The poll interval for `url`: `asked` seconds, by default 1 on loopback
/// (the live-editing loop) and 30 elsewhere, never under 5 for a remote
/// host. Loopback is floored at 0.1 s only to keep the worker off a spin.
pub fn poll_interval(url: &Url, asked: Option<f64>) -> Duration {
    let secs = if is_loopback(url) {
        asked.unwrap_or(1.0).max(0.1)
    } else {
        asked.unwrap_or(30.0).max(5.0)
    };
    Duration::from_secs_f64(secs)
}

/// The agents one `robots.txt` group names, and its rules as `(allow, prefix)`.
type Group = (Vec<String>, Vec<(bool, String)>);

/// Whether `robots.txt` lets [`AGENT`] fetch `path`. The groups naming the
/// agent win over `*`; within them the longest matching `Allow` or
/// `Disallow` prefix decides, a tie going to `Allow`. Wildcards are not read.
pub fn robots_allows(text: &str, path: &str) -> bool {
    let mut groups: Vec<Group> = Vec::new();
    let mut reading_agents = false;
    for line in text.lines() {
        let line = line.split('#').next().unwrap_or_default().trim();
        let Some((key, value)) = line.split_once(':') else {
            continue;
        };
        let value = value.trim();
        match key.trim().to_ascii_lowercase().as_str() {
            "user-agent" => {
                if !reading_agents {
                    groups.push((Vec::new(), Vec::new()));
                    reading_agents = true;
                }
                if let Some(group) = groups.last_mut() {
                    group.0.push(value.to_ascii_lowercase());
                }
            }
            rule @ ("allow" | "disallow") => {
                reading_agents = false;
                if let Some(group) = groups.last_mut()
                    && !value.is_empty()
                {
                    group.1.push((rule == "allow", value.to_string()));
                }
            }
            _ => {}
        }
    }
    let naming = |agent: &str| {
        groups
            .iter()
            .filter(|g| g.0.iter().any(|a| a == agent))
            .flat_map(|g| g.1.iter())
            .collect::<Vec<_>>()
    };
    let mut rules = naming(AGENT);
    if rules.is_empty() {
        rules = naming("*");
    }
    rules
        .into_iter()
        .filter(|(_, prefix)| path.starts_with(prefix.as_str()))
        .max_by_key(|(allow, prefix)| (prefix.len(), *allow))
        .is_none_or(|(allow, _)| *allow)
}

pub enum Fetched {
    Fresh(Vec<u8>, Validators),
    NotModified,
}

/// The API of one site, through a [`Fetch`].
pub struct Client {
    api: Url,
    fetch: Box<dyn Fetch>,
}

impl Client {
    pub fn new(api: Url, fetch: Box<dyn Fetch>) -> Self {
        Self { api, fetch }
    }

    fn url(&self, rel: &str) -> Result<Url> {
        self.api
            .join(rel)
            .with_context(|| format!("joining {rel} onto {}", self.api))
    }

    fn get(&self, url: &Url, since: &Validators) -> Result<Fetched> {
        let response = self.fetch.get(url, since)?;
        match response.status {
            304 => Ok(Fetched::NotModified),
            200..=299 if response.body.len() > MAX_BODY => {
                bail!("GET {url}: the body is larger than 10 MiB")
            }
            200..=299 => Ok(Fetched::Fresh(response.body, response.validators)),
            status => bail!("GET {url}: HTTP {status}"),
        }
    }

    fn json<T: serde::de::DeserializeOwned>(&self, url: &Url) -> Result<T> {
        match self.get(url, &Validators::default())? {
            Fetched::Fresh(body, _) => {
                serde_json::from_slice(&body).with_context(|| format!("parsing {url}"))
            }
            Fetched::NotModified => bail!("GET {url}: a 304 to an unconditional request"),
        }
    }

    fn conditional<T: serde::de::DeserializeOwned>(
        &self,
        url: &Url,
        since: &Validators,
    ) -> Result<Option<(T, Validators)>> {
        match self.get(url, since)? {
            Fetched::Fresh(body, validators) => {
                let value =
                    serde_json::from_slice(&body).with_context(|| format!("parsing {url}"))?;
                Ok(Some((value, validators)))
            }
            Fetched::NotModified => Ok(None),
        }
    }

    /// Fails when the origin's `robots.txt` disallows the API directory. A
    /// missing `robots.txt` (any 4xx) allows everything.
    pub fn robots(&self) -> Result<()> {
        let url = self.url("/robots.txt")?;
        let response = self.fetch.get(&url, &Validators::default())?;
        match response.status {
            400..=499 => Ok(()),
            200..=299 if response.body.len() > MAX_BODY => {
                bail!("GET {url}: the body is larger than 10 MiB")
            }
            200..=299 => {
                let text = String::from_utf8_lossy(&response.body);
                if robots_allows(&text, self.api.path()) {
                    Ok(())
                } else {
                    bail!(
                        "{url} disallows {} for {AGENT}; not reading this site",
                        self.api.path()
                    )
                }
            }
            status => bail!("GET {url}: HTTP {status}"),
        }
    }

    pub fn manifest(&self, since: &Validators) -> Result<Option<(Manifest, Validators)>> {
        self.conditional(&self.url(&manifest_path())?, since)
    }

    pub fn index(&self, since: &Validators) -> Result<Option<(Vec<Summary>, Validators)>> {
        let found: Option<(Index, Validators)> =
            self.conditional(&self.url(&index_path())?, since)?;
        Ok(found.map(|(index, v)| (index.ideas, v)))
    }

    pub fn search_url(&self, q: &str, offset: usize, limit: usize) -> Result<Url> {
        let mut url = self.url("ideas")?;
        url.query_pairs_mut()
            .append_pair("q", q)
            .append_pair("limit", &limit.to_string())
            .append_pair("offset", &offset.to_string());
        Ok(url)
    }

    pub fn search(&self, q: &str, offset: usize, limit: usize) -> Result<Page> {
        self.json(&self.search_url(q, offset, limit)?)
    }

    pub fn idea_url(&self, name: &str) -> Result<Url> {
        self.url(&format!(
            "ideas/{}.json",
            encode(&rookery_api::segment(name))
        ))
    }

    pub fn idea(&self, name: &str) -> Result<Idea> {
        self.json(&self.idea_url(name)?)
    }
}

/// Work the viewer hands the worker thread.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Command {
    /// One page of `q`; the reply carries `req` back so a superseded query's
    /// pages can be dropped.
    Search {
        req: u64,
        q: String,
        offset: usize,
        limit: usize,
    },
    Idea(String),
    /// Poll now, as though nothing had been seen before.
    Reload,
}

/// The viewer's side of an HTTP source: it sends [`Command`]s and the
/// answers arrive as [`Event`]s.
pub struct Http {
    tx: Sender<Command>,
    search: bool,
}

impl Source for Http {
    fn index(&self) -> Result<Vec<Summary>> {
        bail!("an HTTP source lists its ideas from its worker thread")
    }

    fn idea(&self, _name: &str) -> Result<Idea> {
        bail!("an HTTP source reads ideas on its worker thread")
    }

    fn background(&self) -> bool {
        true
    }

    fn request_idea(&self, name: &str) {
        let _ = self.tx.send(Command::Idea(name.to_string()));
    }

    fn searches(&self) -> bool {
        self.search
    }

    fn search(&self, req: u64, q: &str, offset: usize, limit: usize) {
        let _ = self.tx.send(Command::Search {
            req,
            q: q.to_string(),
            offset,
            limit,
        });
    }

    fn reload(&self) {
        let _ = self.tx.send(Command::Reload);
    }
}

/// Everything the worker thread remembers between requests.
pub struct Worker {
    client: Client,
    search: bool,
    manifest: Validators,
    index: Validators,
    last: Vec<Summary>,
}

impl Worker {
    /// Checks `robots.txt`, reads the manifest, and reads either the first
    /// page of every idea (a search host) or the whole index. The returned
    /// event is the viewer's first list.
    pub fn connect(client: Client) -> Result<(Self, Event)> {
        client.robots()?;
        let (manifest, validators) = client
            .manifest(&Validators::default())?
            .context("the manifest answered 304 to an unconditional request")?;
        let mut worker = Self {
            client,
            search: manifest.capabilities.iter().any(|c| c == "search"),
            manifest: validators,
            index: Validators::default(),
            last: Vec::new(),
        };
        let first = if worker.search {
            let page = worker.client.search("", 0, PAGE_SIZE)?;
            Event::Page {
                req: 0,
                result: Ok(page),
            }
        } else {
            match worker.poll_index()? {
                Some(load) => Event::Load(Ok(load)),
                None => bail!("index.json answered 304 to an unconditional request"),
            }
        };
        Ok((worker, first))
    }

    fn poll_index(&mut self) -> Result<Option<Load>> {
        let Some((summaries, validators)) = self.client.index(&self.index)? else {
            return Ok(None);
        };
        let changed = summaries
            .iter()
            .filter(|s| !self.last.contains(s))
            .map(|s| s.name.clone())
            .collect();
        self.index = validators;
        self.last = summaries.clone();
        Ok(Some(Load {
            summaries,
            stats: Stats::default(),
            loaded_at: SystemTime::now(),
            files: Default::default(),
            changed,
        }))
    }

    /// One poll. A search host is watched through its manifest alone; a
    /// static host through its manifest and `index.json`.
    pub fn poll(&mut self) -> Event {
        match self.try_poll() {
            Ok(event) => event,
            Err(e) => Event::Load(Err(format!("{e:#}"))),
        }
    }

    fn try_poll(&mut self) -> Result<Event> {
        let manifest_changed = match self.client.manifest(&self.manifest)? {
            Some((_, validators)) => {
                self.manifest = validators;
                true
            }
            None => false,
        };
        if self.search {
            return Ok(if manifest_changed {
                Event::Changed(SystemTime::now())
            } else {
                Event::Checked(SystemTime::now())
            });
        }
        Ok(match self.poll_index()? {
            Some(load) => Event::Load(Ok(load)),
            None => Event::Checked(SystemTime::now()),
        })
    }

    pub fn handle(&mut self, command: Command) -> Event {
        match command {
            Command::Search {
                req,
                q,
                offset,
                limit,
            } => Event::Page {
                req,
                result: self
                    .client
                    .search(&q, offset, limit.min(MAX_LIMIT))
                    .map_err(|e| format!("{e:#}")),
            },
            Command::Idea(name) => {
                let detail = self.client.idea(&name).map_err(|e| format!("{e:#}"));
                Event::Idea { name, detail }
            }
            Command::Reload => {
                self.manifest = Validators::default();
                self.index = Validators::default();
                self.poll()
            }
        }
    }

    /// Starts the worker thread, polling every `interval` between commands.
    /// A poll error identical to the last one sent is not repeated.
    pub fn spawn(mut self, interval: Duration) -> std::io::Result<(Http, Receiver<Event>)> {
        let (commands, inbox) = channel::<Command>();
        let (tx, events) = channel();
        let search = self.search;
        std::thread::Builder::new()
            .name("rookery-tui-http".into())
            .spawn(move || {
                let mut next_poll = Instant::now() + interval;
                let mut last_error: Option<String> = None;
                loop {
                    let wait = next_poll.saturating_duration_since(Instant::now());
                    let event = match inbox.recv_timeout(wait) {
                        Ok(command) => self.handle(command),
                        Err(RecvTimeoutError::Timeout) => {
                            next_poll = Instant::now() + interval;
                            let event = self.poll();
                            let error = match &event {
                                Event::Load(Err(e)) => Some(e.clone()),
                                _ => None,
                            };
                            let repeated = error.is_some() && error == last_error;
                            last_error = error;
                            if repeated {
                                continue;
                            }
                            event
                        }
                        Err(RecvTimeoutError::Disconnected) => break,
                    };
                    if tx.send(event).is_err() {
                        break;
                    }
                }
            })?;
        Ok((
            Http {
                tx: commands,
                search,
            },
            events,
        ))
    }
}

#[cfg(test)]
pub mod tests {
    use super::*;
    use std::collections::HashMap;
    use std::sync::{Arc, Mutex};

    /// Answers from a map of URL to (status, body, etag); every request is
    /// logged with the `If-None-Match` it carried. An unknown URL is a 404.
    type Route = (u16, Vec<u8>, Option<String>);
    type Logged = (String, Option<String>);

    #[derive(Clone, Default)]
    pub struct Canned {
        pub routes: Arc<Mutex<HashMap<String, Route>>>,
        pub log: Arc<Mutex<Vec<Logged>>>,
    }

    impl Canned {
        pub fn route(&self, url: &str, status: u16, body: impl Into<Vec<u8>>, etag: Option<&str>) {
            self.routes.lock().unwrap().insert(
                url.to_string(),
                (status, body.into(), etag.map(str::to_owned)),
            );
        }

        pub fn requested(&self) -> Vec<String> {
            self.log
                .lock()
                .unwrap()
                .iter()
                .map(|(u, _)| u.clone())
                .collect()
        }

        pub fn count(&self, url: &str) -> usize {
            self.requested().iter().filter(|u| *u == url).count()
        }
    }

    impl Fetch for Canned {
        fn get(&self, url: &Url, since: &Validators) -> Result<Response> {
            self.log
                .lock()
                .unwrap()
                .push((url.to_string(), since.etag.clone()));
            let routes = self.routes.lock().unwrap();
            let Some((status, body, etag)) = routes.get(url.as_str()).cloned() else {
                return Ok(Response {
                    status: 404,
                    body: Vec::new(),
                    validators: Validators::default(),
                });
            };
            let fresh = etag.is_none() || since.etag != etag;
            Ok(Response {
                status: if status == 200 && !fresh { 304 } else { status },
                body: if fresh { body } else { Vec::new() },
                validators: Validators {
                    etag,
                    last_modified: None,
                },
            })
        }
    }

    const SITE: &str = "https://example.org/site/";
    const API: &str = "https://example.org/site/rookery/api/";

    fn fixture(rel: &str) -> Vec<u8> {
        std::fs::read(
            crate::source::tests::fixture_site()
                .join("rookery/api")
                .join(rel),
        )
        .unwrap()
    }

    fn manifest(search: bool) -> String {
        let caps = if search {
            r#"["index", "idea", "tag", "search"]"#
        } else {
            r#"["index", "idea", "tag"]"#
        };
        format!(r#"{{"api": 1, "schema": "s", "count": 6, "capabilities": {caps}}}"#)
    }

    fn page(total: usize, offset: usize, names: &[&str]) -> String {
        let ideas: Vec<String> = names
            .iter()
            .map(|n| format!(r#"{{"name": "{n}", "tags": []}}"#))
            .collect();
        format!(
            r#"{{"api": 1, "total": {total}, "offset": {offset}, "limit": 200, "ideas": [{}]}}"#,
            ideas.join(",")
        )
    }

    fn client(fetch: &Canned) -> Client {
        Client::new(api_base(SITE).unwrap(), Box::new(fetch.clone()))
    }

    fn static_host() -> Canned {
        let fetch = Canned::default();
        fetch.route(
            &format!("{API}manifest.json"),
            200,
            manifest(false),
            Some("\"m1\""),
        );
        fetch.route(
            &format!("{API}index.json"),
            200,
            fixture("index.json"),
            Some("\"i1\""),
        );
        fetch
    }

    fn search_host() -> Canned {
        let fetch = Canned::default();
        fetch.route(
            &format!("{API}manifest.json"),
            200,
            manifest(true),
            Some("\"m1\""),
        );
        fetch.route(
            &format!("{API}ideas?q=&limit=200&offset=0"),
            200,
            page(2, 0, &["a", "b"]),
            None,
        );
        fetch
    }

    #[test]
    fn the_api_base_joins_without_doubling_slashes() {
        for arg in [
            "https://example.org/site",
            "https://example.org/site/",
            "https://example.org/site/rookery/api",
            "https://example.org/site/rookery/api/",
            "https://example.org/site/rookery/api/manifest.json",
            "https://example.org/site/?x=1#y",
        ] {
            assert_eq!(api_base(arg).unwrap().as_str(), API, "{arg}");
        }
        assert_eq!(
            api_base("http://127.0.0.1:7878").unwrap().as_str(),
            "http://127.0.0.1:7878/rookery/api/"
        );
        assert!(api_base("ftp://example.org/").is_err());
    }

    #[test]
    fn an_idea_url_percent_encodes_its_segment_once() {
        let c = client(&Canned::default());
        assert_eq!(
            c.idea_url("cafe notes").unwrap().as_str(),
            format!("{API}ideas/cafe%20notes.json")
        );
        assert_eq!(
            c.idea_url("a/b").unwrap().as_str(),
            format!("{API}ideas/a~2Fb.json")
        );
        assert_eq!(
            c.idea_url("é#?").unwrap().as_str(),
            format!("{API}ideas/%C3%A9%23~3F.json")
        );
    }

    #[test]
    fn a_search_host_sends_q_with_plus_encoded_and_pages() {
        let fetch = search_host();
        let (mut worker, first) = Worker::connect(client(&fetch)).unwrap();
        assert!(worker.search);
        assert!(matches!(first, Event::Page { req: 0, result: Ok(ref p) } if p.total == 2));
        fetch.route(
            &format!("{API}ideas?q=%2Bschool+media&limit=200&offset=200"),
            200,
            page(201, 200, &["z"]),
            None,
        );
        let event = worker.handle(Command::Search {
            req: 3,
            q: "+school media".into(),
            offset: 200,
            limit: PAGE_SIZE,
        });
        let Event::Page { req, result } = event else {
            panic!("not a page")
        };
        assert_eq!(req, 3);
        assert_eq!(result.unwrap().ideas[0].name, "z");
        assert_eq!(
            fetch.count(&format!("{API}index.json")),
            0,
            "a search host's index is never read"
        );
    }

    #[test]
    fn a_static_host_loads_index_json_once_and_checks_it_conditionally() {
        let fetch = static_host();
        let (mut worker, first) = Worker::connect(client(&fetch)).unwrap();
        assert!(!worker.search);
        let Event::Load(Ok(load)) = first else {
            panic!("not a load")
        };
        assert_eq!(load.summaries.len(), 6);
        assert_eq!(load.changed.len(), 6);
        assert!(
            matches!(worker.poll(), Event::Checked(_)),
            "a 304 keeps the list"
        );
        let log = fetch.log.lock().unwrap().clone();
        let index_gets: Vec<_> = log
            .iter()
            .filter(|(u, _)| u.ends_with("index.json"))
            .collect();
        assert_eq!(index_gets.len(), 2);
        assert_eq!(index_gets[1].1.as_deref(), Some("\"i1\""));
    }

    #[test]
    fn a_changed_static_index_reports_the_changed_names() {
        let fetch = static_host();
        let (mut worker, _) = Worker::connect(client(&fetch)).unwrap();
        let mut index: Index = serde_json::from_slice(&fixture("index.json")).unwrap();
        index.ideas[0].title = Some("Renamed".into());
        fetch.route(
            &format!("{API}index.json"),
            200,
            serde_json::to_vec(&index).unwrap(),
            Some("\"i2\""),
        );
        let Event::Load(Ok(load)) = worker.poll() else {
            panic!("not a load")
        };
        assert_eq!(load.changed, [index.ideas[0].name.clone()]);
    }

    #[test]
    fn a_search_host_polls_its_manifest_and_reports_a_change() {
        let fetch = search_host();
        let (mut worker, _) = Worker::connect(client(&fetch)).unwrap();
        assert!(matches!(worker.poll(), Event::Checked(_)));
        fetch.route(
            &format!("{API}manifest.json"),
            200,
            manifest(true),
            Some("\"m2\""),
        );
        assert!(matches!(worker.poll(), Event::Changed(_)));
        assert!(matches!(worker.poll(), Event::Checked(_)));
        assert!(matches!(worker.handle(Command::Reload), Event::Changed(_)));
    }

    #[test]
    fn details_fetch_exactly_one_idea_file() {
        let fetch = static_host();
        fetch.route(
            &format!("{API}ideas/cafe%20notes.json"),
            200,
            fixture("ideas/cafe notes.json"),
            None,
        );
        let (mut worker, _) = Worker::connect(client(&fetch)).unwrap();
        let before = fetch.requested().len();
        let Event::Idea { name, detail } = worker.handle(Command::Idea("cafe notes".into())) else {
            panic!("not an idea")
        };
        assert_eq!(name, "cafe notes");
        assert_eq!(detail.unwrap().name, "cafe notes");
        assert_eq!(
            fetch.requested()[before..],
            [format!("{API}ideas/cafe%20notes.json")]
        );
    }

    #[test]
    fn an_oversize_body_is_an_error() {
        let fetch = static_host();
        fetch.route(
            &format!("{API}index.json"),
            200,
            vec![b' '; MAX_BODY + 1],
            None,
        );
        let err = Worker::connect(client(&fetch)).err().unwrap().to_string();
        assert!(err.contains("larger than 10 MiB"), "{err}");
    }

    #[test]
    fn a_failed_poll_is_a_load_error() {
        let fetch = static_host();
        let (mut worker, _) = Worker::connect(client(&fetch)).unwrap();
        fetch.route(&format!("{API}manifest.json"), 500, "", None);
        let Event::Load(Err(e)) = worker.poll() else {
            panic!("not an error")
        };
        assert!(e.contains("HTTP 500"), "{e}");
    }

    #[test]
    fn robots_disallowing_the_api_refuses_before_any_other_request() {
        let fetch = static_host();
        fetch.route(
            "https://example.org/robots.txt",
            200,
            "User-agent: *\nDisallow: /site/rookery/\n",
            None,
        );
        let err = Worker::connect(client(&fetch)).err().unwrap().to_string();
        assert!(err.contains("disallows /site/rookery/api/"), "{err}");
        assert_eq!(fetch.requested(), ["https://example.org/robots.txt"]);
    }

    #[test]
    fn robots_rules_pick_the_named_group_and_the_longest_prefix() {
        let path = "/rookery/api/";
        assert!(robots_allows("", path));
        assert!(!robots_allows("User-agent: *\nDisallow: /", path));
        assert!(robots_allows("User-agent: *\nDisallow:", path));
        assert!(robots_allows(
            "User-agent: *\nDisallow: /\nAllow: /rookery/api/",
            path
        ));
        assert!(robots_allows(
            "User-agent: rookery-tui\nAllow: /\n\nUser-agent: *\nDisallow: /",
            path
        ));
        assert!(!robots_allows(
            "User-agent: other\nUser-agent: rookery-tui\nDisallow: /rookery\n\nUser-agent: *\nAllow: /",
            path
        ));
        assert!(robots_allows(
            "User-agent: *\nDisallow: /private # note",
            path
        ));
    }

    #[test]
    fn loopback_polls_every_second_and_remote_every_thirty() {
        let local = Url::parse("http://127.0.0.1:7878/").unwrap();
        let named = Url::parse("http://localhost/").unwrap();
        let v6 = Url::parse("http://[::1]:7878/").unwrap();
        let remote = Url::parse("https://example.org/").unwrap();
        for url in [&local, &named, &v6] {
            assert_eq!(poll_interval(url, None), Duration::from_secs(1), "{url}");
        }
        assert_eq!(poll_interval(&local, Some(0.5)), Duration::from_millis(500));
        assert_eq!(poll_interval(&remote, None), Duration::from_secs(30));
        assert_eq!(poll_interval(&remote, Some(1.0)), Duration::from_secs(5));
        assert_eq!(poll_interval(&remote, Some(60.0)), Duration::from_secs(60));
    }

    /// Serves `responses` in order, one per connection, on a loopback port,
    /// and hands back each request's head.
    fn serve(responses: Vec<Vec<u8>>) -> (Url, std::thread::JoinHandle<Vec<String>>) {
        use std::io::{BufRead, BufReader, Write};
        let listener = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let url = Url::parse(&format!("http://{}/", listener.local_addr().unwrap())).unwrap();
        let handle = std::thread::spawn(move || {
            let mut heads = Vec::new();
            for response in responses {
                let (mut stream, _) = listener.accept().unwrap();
                let mut reader = BufReader::new(stream.try_clone().unwrap());
                let mut head = String::new();
                loop {
                    let mut line = String::new();
                    reader.read_line(&mut line).unwrap();
                    if line.trim().is_empty() {
                        break;
                    }
                    head.push_str(&line);
                }
                heads.push(head);
                let _ = stream.write_all(&response);
            }
            heads
        });
        (url, handle)
    }

    fn http(status: &str, headers: &str, body: &[u8]) -> Vec<u8> {
        let mut out = format!(
            "HTTP/1.1 {status}\r\n{headers}Content-Length: {}\r\nConnection: close\r\n\r\n",
            body.len()
        )
        .into_bytes();
        out.extend_from_slice(body);
        out
    }

    #[test]
    fn the_network_fetch_sends_its_agent_and_validators_and_caps_bodies() {
        let big = vec![b'x'; MAX_BODY + 10];
        let (base, server) = serve(vec![
            http("200 OK", "ETag: \"e1\"\r\n", b"hi"),
            http("304 Not Modified", "", b""),
            http("200 OK", "", &big),
        ]);
        let fetch = Reqwest::new().unwrap();
        let first = fetch.get(&base, &Validators::default()).unwrap();
        assert_eq!(first.body, b"hi");
        assert_eq!(first.validators.etag.as_deref(), Some("\"e1\""));
        let second = fetch.get(&base, &first.validators).unwrap();
        assert_eq!(second.status, 304);
        let third = fetch.get(&base, &Validators::default()).unwrap();
        assert_eq!(third.body.len(), MAX_BODY + 1);
        let heads = server.join().unwrap();
        let lower: Vec<String> = heads.iter().map(|h| h.to_ascii_lowercase()).collect();
        assert!(
            lower[0].contains("user-agent: rookery-tui/"),
            "{}",
            heads[0]
        );
        assert!(lower[1].contains("if-none-match: \"e1\""), "{}", heads[1]);
    }

    /// Reads a live site named by `ROOKERY_LIVE_URL`: `just live`.
    #[test]
    #[ignore = "reaches the network; run with `just live` and ROOKERY_LIVE_URL set"]
    fn a_live_site_connects() {
        let Ok(site) = std::env::var("ROOKERY_LIVE_URL") else {
            eprintln!("ROOKERY_LIVE_URL is unset; nothing to read");
            return;
        };
        let client = Client::new(api_base(&site).unwrap(), Box::new(Reqwest::new().unwrap()));
        let (_, first) = Worker::connect(client).unwrap();
        match first {
            Event::Page { result, .. } => assert!(result.is_ok()),
            Event::Load(result) => assert!(result.is_ok()),
            _ => panic!("unexpected first event"),
        }
    }
}
