//! The viewer's state: every summary from the index, the filtered and sorted
//! rows over them, the panes, and a cache of the full ideas the details pane
//! has read. Against a search host the summaries are the pages the server
//! has sent for the current query. Nothing here touches the terminal.

use crate::http::PAGE_SIZE;
use crate::source::{Event, Load, Source, Stats};
use ratatui::widgets::ListState;
use rookery_api::{Idea, Page, SearchQuery, Summary};
use std::collections::{HashMap, HashSet};
use std::time::{Duration, Instant, SystemTime};

/// How long the search text must sit still before a search host is asked.
pub const SEARCH_DEBOUNCE: Duration = Duration::from_millis(250);

/// A search host's next page is asked for once the cursor is this close to
/// the last row it has.
const PAGE_AHEAD: usize = 20;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Order {
    Name,
    /// Newest first; ideas with no date last.
    Created,
    /// By the first tag name, then name; untagged ideas last.
    FirstTag,
}

impl Order {
    fn next(self) -> Self {
        match self {
            Self::Name => Self::Created,
            Self::Created => Self::FirstTag,
            Self::FirstTag => Self::Name,
        }
    }

    pub fn label(self) -> &'static str {
        match self {
            Self::Name => "by name",
            Self::Created => "by created",
            Self::FirstTag => "by first tag",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Focus {
    List,
    Detail,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum InputMode {
    Normal,
    Search,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Overlay {
    None,
    Help,
}

/// A full idea, or why it could not be read.
pub type Detail = Result<Idea, String>;

pub struct App {
    source: Box<dyn Source>,
    pub summaries: Vec<Summary>,
    /// Indices into `summaries`, filtered by the search and in `order`.
    pub rows: Vec<usize>,
    pub list: ListState,
    pub search: String,
    pub input_mode: InputMode,
    pub overlay: Overlay,
    pub focus: Focus,
    pub order: Order,
    pub detail_hidden: bool,
    pub stacked: bool,
    pub detail_scroll: u16,
    pub flash: Option<String>,
    /// Where the ideas come from, as the user named it.
    pub origin: String,
    pub stats: Stats,
    pub loaded_at: Option<SystemTime>,
    /// Why the last reload failed; the previous ideas stay on screen.
    pub load_error: Option<String>,
    /// When a poll last found nothing new.
    pub checked_at: Option<SystemTime>,
    /// How many ideas a search host matches for the current query.
    pub total: Option<usize>,
    cache: HashMap<String, Detail>,
    /// Ideas asked of a background source and not yet answered.
    pending: HashSet<String>,
    /// Names requested before the last change; the reply still owed for each
    /// is from the old site and is dropped on arrival.
    stale: HashSet<String>,
    /// The id of the newest search sent; replies to older ones are dropped.
    search_req: u64,
    /// The text that search was for.
    sent_query: String,
    /// When the edited search text is due to be sent.
    search_due: Option<Instant>,
    page_pending: bool,
    /// Whether the reply to the newest search keeps the cursor near its old
    /// index when its idea is gone, as a refresh does, rather than going to
    /// the top as a new query does.
    keep_place: bool,
}

impl App {
    pub fn new(source: Box<dyn Source>, summaries: Vec<Summary>) -> Self {
        let mut app = Self {
            source,
            summaries,
            rows: Vec::new(),
            list: ListState::default(),
            search: String::new(),
            input_mode: InputMode::Normal,
            overlay: Overlay::None,
            focus: Focus::List,
            order: Order::Name,
            detail_hidden: false,
            stacked: false,
            detail_scroll: 0,
            flash: None,
            origin: String::new(),
            stats: Stats::default(),
            loaded_at: None,
            load_error: None,
            checked_at: None,
            total: None,
            cache: HashMap::new(),
            pending: HashSet::new(),
            stale: HashSet::new(),
            search_req: 0,
            sent_query: String::new(),
            search_due: None,
            page_pending: false,
            keep_place: false,
        };
        app.reproject();
        app
    }

    pub fn selected(&self) -> Option<&Summary> {
        let row = *self.rows.get(self.list.selected()?)?;
        self.summaries.get(row)
    }

    /// The selected idea's details, once read.
    pub fn detail(&self) -> Option<&Detail> {
        self.cache.get(&self.selected()?.name)
    }

    /// Reads the selected idea when the details pane shows it and it is not
    /// cached yet. Returns whether it read anything, so the caller knows to
    /// redraw over the "loading…" it drew first.
    pub fn ensure_detail(&mut self) -> bool {
        if self.detail_hidden {
            return false;
        }
        let Some(name) = self.selected().map(|s| s.name.clone()) else {
            return false;
        };
        if self.cache.contains_key(&name) {
            return false;
        }
        if self.source.background() {
            if self.pending.insert(name.clone()) {
                self.source.request_idea(&name);
            }
            return false;
        }
        let detail = self.source.idea(&name).map_err(|e| format!("{e:#}"));
        self.cache.insert(name, detail);
        true
    }

    /// The selected idea's source file, for loose-file sources.
    pub fn selected_file(&self) -> Option<std::path::PathBuf> {
        self.source.file_of(&self.selected()?.name)
    }

    /// Takes in whatever a background thread sent.
    pub fn apply_event(&mut self, event: Event) {
        match event {
            Event::Load(Ok(load)) => self.apply_load(load),
            Event::Load(Err(e)) => self.apply_error(e),
            Event::Page { req, result } => self.apply_page(req, result),
            Event::Idea { name, detail } => {
                if self.stale.remove(&name) {
                    return;
                }
                self.pending.remove(&name);
                self.cache.insert(name, detail);
            }
            Event::Checked(at) => {
                self.checked_at = Some(at);
                self.load_error = None;
            }
            Event::Changed(at) => {
                self.checked_at = Some(at);
                self.cache.clear();
                self.stale.extend(self.pending.drain());
                let limit = self.summaries.len().max(PAGE_SIZE);
                self.send_search(limit, true);
            }
        }
    }

    /// Whether the server, not the viewer, filters by the search text.
    fn server_search(&self) -> bool {
        self.source.searches()
    }

    /// Call after every edit of the search text: a local list re-filters at
    /// once, a search host is asked once the text has been still for
    /// [`SEARCH_DEBOUNCE`].
    pub fn search_edited(&mut self) {
        if self.server_search() {
            self.search_due = Some(Instant::now() + SEARCH_DEBOUNCE);
        } else {
            self.reproject();
        }
    }

    /// Sends a search that has come due by `now`.
    pub fn tick(&mut self, now: Instant) {
        if self.search_due.is_some_and(|due| due <= now) {
            self.search_due = None;
            if self.search != self.sent_query {
                self.send_search(PAGE_SIZE, false);
            }
        }
    }

    /// Asks for a poll now.
    pub fn reload(&mut self) {
        self.source.reload();
        self.flash = Some("reloading…".into());
    }

    fn send_search(&mut self, limit: usize, keep_place: bool) {
        self.search_req += 1;
        self.sent_query = self.search.clone();
        self.page_pending = true;
        self.keep_place = keep_place;
        self.source
            .search(self.search_req, &self.sent_query, 0, limit);
    }

    /// Takes in a page of the newest search, dropping one for any older.
    /// The first page replaces the list and later pages extend it.
    pub fn apply_page(&mut self, req: u64, result: Result<Page, String>) {
        if req != self.search_req {
            return;
        }
        self.page_pending = false;
        let page = match result {
            Ok(page) => page,
            Err(e) => return self.apply_error(e),
        };
        self.total = Some(page.total);
        self.loaded_at = Some(SystemTime::now());
        self.load_error = None;
        if page.offset == 0 {
            let keep = self.selected().map(|s| s.name.clone());
            let was = self.list.selected();
            self.summaries = page.ideas;
            self.reproject_onto(keep.clone());
            let survived = keep.is_some_and(|k| self.selected().is_some_and(|s| s.name == k));
            if self.keep_place
                && !survived
                && let Some(was) = was
            {
                self.select(self.rows.len().checked_sub(1).map(|last| was.min(last)));
            } else if !survived {
                self.select_first();
            }
        } else if page.offset == self.summaries.len() {
            self.summaries.extend(page.ideas);
            self.reproject();
        }
        self.fetch_more();
    }

    /// Asks a search host for the next page once the cursor nears the end of
    /// what it has sent.
    fn fetch_more(&mut self) {
        if !self.server_search() || self.page_pending {
            return;
        }
        let have = self.summaries.len();
        if self.total.is_none_or(|total| have >= total) {
            return;
        }
        let near_end = self
            .list
            .selected()
            .is_some_and(|at| at + PAGE_AHEAD >= self.rows.len());
        if near_end {
            self.page_pending = true;
            self.source
                .search(self.search_req, &self.sent_query, have, PAGE_SIZE);
        }
    }

    /// Swaps in a reload. The cursor stays on the idea of the same name, or
    /// else on the nearest index; search text and panes are untouched and
    /// only the cached details of changed ideas are dropped.
    pub fn apply_load(&mut self, load: Load) {
        let keep = self.selected().map(|s| s.name.clone());
        let was = self.list.selected();
        for name in &load.changed {
            self.cache.remove(name);
            if let Some(pending) = self.pending.take(name) {
                self.stale.insert(pending);
            }
        }
        self.source.apply(&load);
        self.summaries = load.summaries;
        self.stats = load.stats;
        self.loaded_at = Some(load.loaded_at);
        self.load_error = None;
        self.reproject_onto(keep.clone());
        let survived = keep.is_some_and(|k| self.selected().is_some_and(|s| s.name == k));
        if !survived && let Some(was) = was {
            self.select(self.rows.len().checked_sub(1).map(|last| was.min(last)));
        }
    }

    /// Records a failed reload; the previous ideas stay.
    pub fn apply_error(&mut self, error: String) {
        self.load_error = Some(error);
    }

    /// Rebuilds `rows` from the search and order, keeping the cursor on the
    /// same idea when it survives the filter.
    pub fn reproject(&mut self) {
        let keep = self.selected().map(|s| s.name.clone());
        self.reproject_onto(keep);
    }

    /// [`App::reproject`], putting the cursor on `keep` when it survives:
    /// after `summaries` is swapped the old cursor indexes the new list.
    fn reproject_onto(&mut self, keep: Option<String>) {
        let query = SearchQuery::parse(&self.search);
        let server = self.server_search();
        let mut rows: Vec<usize> = (0..self.summaries.len())
            .filter(|&i| server || query.matches_summary(&self.summaries[i]))
            .collect();
        let s = &self.summaries;
        match self.order {
            Order::Name => rows.sort_by(|&a, &b| s[a].name.cmp(&s[b].name)),
            Order::Created => rows.sort_by(|&a, &b| {
                let key = |i: usize| (s[i].created.is_none(), std::cmp::Reverse(&s[i].created));
                key(a).cmp(&key(b)).then_with(|| s[a].name.cmp(&s[b].name))
            }),
            Order::FirstTag => rows.sort_by(|&a, &b| {
                let key = |i: usize| (s[i].tags.is_empty(), s[i].tags.first(), &s[i].name);
                key(a).cmp(&key(b))
            }),
        }
        self.rows = rows;
        let at = keep
            .and_then(|name| {
                self.rows
                    .iter()
                    .position(|&i| self.summaries[i].name == name)
            })
            .or(if self.rows.is_empty() { None } else { Some(0) });
        if at != self.list.selected() {
            self.detail_scroll = 0;
        }
        self.list.select(at);
    }

    fn select(&mut self, at: Option<usize>) {
        if at != self.list.selected() {
            self.detail_scroll = 0;
        }
        self.list.select(at);
        self.fetch_more();
    }

    pub fn select_next(&mut self) {
        let at = self
            .list
            .selected()
            .map(|i| (i + 1).min(self.rows.len().saturating_sub(1)));
        self.select(at);
    }

    pub fn select_previous(&mut self) {
        let at = self.list.selected().map(|i| i.saturating_sub(1));
        self.select(at);
    }

    pub fn select_first(&mut self) {
        let at = if self.rows.is_empty() { None } else { Some(0) };
        self.select(at);
    }

    pub fn select_last(&mut self) {
        let at = self.rows.len().checked_sub(1);
        self.select(at);
    }

    pub fn scroll_detail_down(&mut self) {
        self.detail_scroll = self.detail_scroll.saturating_add(1);
    }

    pub fn scroll_detail_up(&mut self) {
        self.detail_scroll = self.detail_scroll.saturating_sub(1);
    }

    pub fn focus_list(&mut self) {
        self.focus = Focus::List;
    }

    pub fn focus_detail(&mut self) {
        self.detail_hidden = false;
        self.focus = Focus::Detail;
    }

    pub fn toggle_detail(&mut self) {
        self.detail_hidden = !self.detail_hidden;
        if self.detail_hidden {
            self.focus = Focus::List;
        }
    }

    pub fn toggle_focus(&mut self) {
        match self.focus {
            Focus::List => self.focus_detail(),
            Focus::Detail => self.focus_list(),
        }
    }

    pub fn toggle_orientation(&mut self) {
        self.stacked = !self.stacked;
    }

    pub fn cycle_order(&mut self) {
        self.order = self.order.next();
        self.reproject();
    }

    pub fn toggle_help(&mut self) {
        self.overlay = match self.overlay {
            Overlay::None => Overlay::Help,
            Overlay::Help => Overlay::None,
        };
    }
}

#[cfg(test)]
pub mod tests {
    use super::*;
    use crate::source::tests::{Counting, fixture_site};
    use crate::source::{Local, Source};
    use std::cell::Cell;
    use std::rc::Rc;

    pub fn fixture_app() -> (App, Rc<Cell<usize>>) {
        let reads = Rc::new(Cell::new(0));
        let source = Counting {
            inner: Local::new(fixture_site()),
            reads: reads.clone(),
        };
        let summaries = source.index().unwrap();
        (App::new(Box::new(source), summaries), reads)
    }

    fn names(app: &App) -> Vec<&str> {
        app.rows
            .iter()
            .map(|&i| app.summaries[i].name.as_str())
            .collect()
    }

    #[test]
    fn showing_details_reads_exactly_one_idea_and_caches_it() {
        let (mut app, reads) = fixture_app();
        assert_eq!(reads.get(), 0, "the index alone reads no idea file");
        assert!(app.detail().is_none());
        assert!(app.ensure_detail());
        assert_eq!(reads.get(), 1);
        assert!(!app.ensure_detail());
        assert_eq!(reads.get(), 1);
        app.select_next();
        app.ensure_detail();
        app.select_previous();
        app.ensure_detail();
        assert_eq!(reads.get(), 2, "returning to an idea uses the cache");
        assert_eq!(
            app.detail().unwrap().as_ref().unwrap().name,
            "attention-economy"
        );
    }

    fn load_of(summaries: Vec<Summary>, changed: &[&str]) -> Load {
        Load {
            summaries,
            stats: Stats::default(),
            loaded_at: SystemTime::now(),
            files: HashMap::new(),
            changed: changed.iter().map(|n| n.to_string()).collect(),
        }
    }

    #[test]
    fn a_reload_keeps_the_cursor_on_the_same_name() {
        let (mut app, _) = fixture_app();
        app.select_last();
        let name = app.selected().unwrap().name.clone();
        let mut summaries = app.summaries.clone();
        summaries.retain(|s| s.name != "attention-economy");
        app.search = String::new();
        app.apply_load(load_of(summaries, &[]));
        assert_eq!(app.selected().unwrap().name, name);
        assert!(app.loaded_at.is_some());
    }

    #[test]
    fn a_reload_that_removes_an_earlier_idea_keeps_the_cursor_on_its_name() {
        let (mut app, _) = fixture_app();
        app.select_next();
        app.select_next();
        let name = app.selected().unwrap().name.clone();
        let mut summaries = app.summaries.clone();
        summaries.retain(|s| s.name != "attention-economy");
        app.apply_load(load_of(summaries, &[]));
        assert_eq!(app.selected().unwrap().name, name);
    }

    #[test]
    fn a_reload_that_removes_the_selection_lands_on_the_nearest_index() {
        let (mut app, _) = fixture_app();
        app.select_next();
        app.select_next();
        let gone = app.selected().unwrap().name.clone();
        let mut summaries = app.summaries.clone();
        summaries.retain(|s| s.name != gone);
        app.apply_load(load_of(summaries, &[]));
        assert_eq!(app.list.selected(), Some(2));
    }

    #[test]
    fn a_reload_drops_only_changed_details_and_keeps_the_search() {
        let (mut app, reads) = fixture_app();
        app.search = "media".into();
        app.reproject();
        app.ensure_detail();
        let first = app.selected().unwrap().name.clone();
        app.apply_load(load_of(app.summaries.clone(), &[]));
        assert!(!app.ensure_detail(), "unchanged idea stays cached");
        app.apply_load(load_of(app.summaries.clone(), &[&first]));
        assert!(app.ensure_detail(), "changed idea reads again");
        assert_eq!(reads.get(), 2);
        assert_eq!(app.search, "media");
    }

    #[test]
    fn a_failed_reload_keeps_the_ideas() {
        let (mut app, _) = fixture_app();
        app.apply_error("boom".into());
        assert_eq!(app.summaries.len(), 6);
        assert_eq!(app.load_error.as_deref(), Some("boom"));
        app.apply_load(load_of(app.summaries.clone(), &[]));
        assert!(app.load_error.is_none());
    }

    #[test]
    fn hidden_details_read_nothing() {
        let (mut app, reads) = fixture_app();
        app.toggle_detail();
        assert!(!app.ensure_detail());
        assert_eq!(reads.get(), 0);
    }

    #[test]
    fn s_cycles_the_three_orders() {
        let (mut app, _) = fixture_app();
        assert_eq!(names(&app)[0], "attention-economy");
        app.cycle_order();
        assert_eq!(app.order, Order::Created);
        assert_eq!(names(&app)[0], "computing-histories");
        assert_eq!(*names(&app).last().unwrap(), "untitled-draft");
        app.cycle_order();
        assert_eq!(app.order, Order::FirstTag);
        assert_eq!(
            names(&app)[0],
            "computing-histories",
            "course-term sorts first"
        );
        assert_eq!(*names(&app).last().unwrap(), "untitled-draft");
        app.cycle_order();
        assert_eq!(app.order, Order::Name);
    }

    #[test]
    fn the_cursor_follows_its_idea_through_a_reorder() {
        let (mut app, _) = fixture_app();
        app.select_last();
        let name = app.selected().unwrap().name.clone();
        app.cycle_order();
        assert_eq!(app.selected().unwrap().name, name);
    }

    type Sent = Rc<std::cell::RefCell<Vec<(u64, String, usize, usize)>>>;

    /// A search host: records every search and idea request it is sent.
    struct Searching {
        sent: Sent,
        ideas: Rc<std::cell::RefCell<Vec<String>>>,
    }

    impl Source for Searching {
        fn index(&self) -> anyhow::Result<Vec<Summary>> {
            unreachable!()
        }
        fn idea(&self, _: &str) -> anyhow::Result<Idea> {
            unreachable!()
        }
        fn background(&self) -> bool {
            true
        }
        fn request_idea(&self, name: &str) {
            self.ideas.borrow_mut().push(name.to_string());
        }
        fn searches(&self) -> bool {
            true
        }
        fn search(&self, req: u64, q: &str, offset: usize, limit: usize) {
            self.sent
                .borrow_mut()
                .push((req, q.to_string(), offset, limit));
        }
    }

    fn summaries(from: usize, n: usize) -> Vec<Summary> {
        (from..from + n)
            .map(|i| {
                serde_json::from_value(serde_json::json!({"name": format!("n{i:04}")})).unwrap()
            })
            .collect()
    }

    fn page(total: usize, offset: usize, n: usize) -> Result<Page, String> {
        Ok(Page {
            api: 1,
            total,
            offset,
            limit: PAGE_SIZE,
            ideas: summaries(offset, n),
        })
    }

    fn searching_app() -> (App, Sent, Rc<std::cell::RefCell<Vec<String>>>) {
        let sent = Sent::default();
        let ideas = Rc::default();
        let source = Searching {
            sent: sent.clone(),
            ideas: Rc::clone(&ideas),
        };
        let mut app = App::new(Box::new(source), Vec::new());
        app.apply_event(Event::Page {
            req: 0,
            result: page(450, 0, 200),
        });
        (app, sent, ideas)
    }

    #[test]
    fn a_search_host_is_asked_once_the_text_sits_still() {
        let (mut app, sent, _) = searching_app();
        assert_eq!(app.rows.len(), 200);
        for c in "zz".chars() {
            app.search.push(c);
            app.search_edited();
        }
        app.tick(Instant::now());
        assert!(sent.borrow().is_empty(), "not before the debounce");
        assert_eq!(app.rows.len(), 200, "the server filters, not the viewer");
        app.tick(Instant::now() + SEARCH_DEBOUNCE);
        assert_eq!(*sent.borrow(), [(1, "zz".to_string(), 0, PAGE_SIZE)]);
        app.tick(Instant::now() + SEARCH_DEBOUNCE * 2);
        assert_eq!(sent.borrow().len(), 1, "sent once");
    }

    #[test]
    fn a_reply_to_a_superseded_query_is_dropped() {
        let (mut app, _, _) = searching_app();
        app.search = "a".into();
        app.tick(Instant::now());
        app.search_edited();
        app.tick(Instant::now() + SEARCH_DEBOUNCE);
        app.search = "ab".into();
        app.search_edited();
        app.tick(Instant::now() + SEARCH_DEBOUNCE);
        app.apply_page(1, page(1, 0, 1));
        assert_eq!(app.total, Some(450), "request 1 is stale");
        app.apply_page(2, page(3, 0, 3));
        assert_eq!(app.total, Some(3));
        assert_eq!(app.rows.len(), 3);
    }

    #[test]
    fn the_next_page_is_asked_for_near_the_end_and_appended() {
        let (mut app, sent, _) = searching_app();
        for _ in 0..170 {
            app.select_next();
        }
        assert!(sent.borrow().is_empty());
        for _ in 0..10 {
            app.select_next();
        }
        assert_eq!(*sent.borrow(), [(0, String::new(), 200, PAGE_SIZE)]);
        app.select_next();
        assert_eq!(sent.borrow().len(), 1, "one page at a time");
        app.apply_page(0, page(450, 200, 200));
        assert_eq!(app.summaries.len(), 400);
        assert_eq!(app.selected().unwrap().name, "n0181");
    }

    #[test]
    fn a_changed_host_is_asked_again_and_the_cursor_keeps_its_name() {
        let (mut app, sent, _) = searching_app();
        app.select_next();
        app.select_next();
        app.apply_event(Event::Changed(SystemTime::now()));
        assert_eq!(*sent.borrow(), [(1, String::new(), 0, PAGE_SIZE)]);
        let mut fresh = summaries(0, 200);
        fresh.remove(0);
        app.apply_page(
            1,
            Ok(Page {
                api: 1,
                total: 449,
                offset: 0,
                limit: PAGE_SIZE,
                ideas: fresh,
            }),
        );
        assert_eq!(app.selected().unwrap().name, "n0002");
    }

    #[test]
    fn a_background_detail_is_asked_once_and_shown_when_it_arrives() {
        let (mut app, _, ideas) = searching_app();
        assert!(!app.ensure_detail());
        assert!(!app.ensure_detail());
        assert_eq!(*ideas.borrow(), ["n0000"]);
        assert!(app.detail().is_none());
        app.apply_event(Event::Idea {
            name: "n0000".into(),
            detail: Err("gone".into()),
        });
        assert_eq!(app.detail().unwrap().as_ref().unwrap_err(), "gone");
    }

    #[test]
    fn an_idea_reply_from_before_a_change_is_not_cached() {
        let (mut app, _, _) = searching_app();
        let name = app.selected().unwrap().name.clone();
        app.ensure_detail();
        app.apply_event(Event::Changed(SystemTime::now()));
        app.apply_event(Event::Idea {
            name: name.clone(),
            detail: Err("old".into()),
        });
        assert!(app.detail().is_none(), "the old reply is dropped");
        app.ensure_detail();
        app.apply_event(Event::Idea {
            name,
            detail: Err("new".into()),
        });
        assert_eq!(app.detail().unwrap().as_ref().unwrap_err(), "new");
    }

    #[test]
    fn an_idea_reply_from_before_a_reload_that_changed_it_is_not_cached() {
        let (mut app, _, _) = searching_app();
        let name = app.selected().unwrap().name.clone();
        app.ensure_detail();
        let summaries = app.summaries.clone();
        app.apply_load(load_of(summaries, &[name.as_str()]));
        app.apply_event(Event::Idea {
            name: name.clone(),
            detail: Err("old".into()),
        });
        assert!(app.detail().is_none(), "the old reply is dropped");
        app.ensure_detail();
        app.apply_event(Event::Idea {
            name,
            detail: Err("new".into()),
        });
        assert_eq!(app.detail().unwrap().as_ref().unwrap_err(), "new");
    }
}
