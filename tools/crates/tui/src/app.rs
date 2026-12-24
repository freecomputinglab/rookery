//! The viewer's state: every summary from the index, the filtered and sorted
//! rows over them, the panes, and a cache of the full ideas the details pane
//! has read. Nothing here touches the terminal.

use crate::source::{Load, Source, Stats};
use ratatui::widgets::ListState;
use rookery_api::{Idea, SearchQuery, Summary};
use std::collections::HashMap;
use std::time::SystemTime;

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
    cache: HashMap<String, Detail>,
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
            cache: HashMap::new(),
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
        let detail = self.source.idea(&name).map_err(|e| format!("{e:#}"));
        self.cache.insert(name, detail);
        true
    }

    /// The selected idea's source file, for loose-file sources.
    pub fn selected_file(&self) -> Option<std::path::PathBuf> {
        self.source.file_of(&self.selected()?.name)
    }

    /// Swaps in a reload. The cursor stays on the idea of the same name, or
    /// else on the nearest index; search text and panes are untouched and
    /// only the cached details of changed ideas are dropped.
    pub fn apply_load(&mut self, load: Load) {
        let keep = self.selected().map(|s| s.name.clone());
        let was = self.list.selected();
        for name in &load.changed {
            self.cache.remove(name);
        }
        self.source.apply(&load);
        self.summaries = load.summaries;
        self.stats = load.stats;
        self.loaded_at = Some(load.loaded_at);
        self.load_error = None;
        self.reproject();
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
        let query = SearchQuery::parse(&self.search);
        let mut rows: Vec<usize> = (0..self.summaries.len())
            .filter(|&i| query.matches_summary(&self.summaries[i]))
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
}
