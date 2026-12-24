//! Drawing. [`App::draw`] takes a `Frame` and touches nothing else, so the
//! tests draw into ratatui's in-memory `TestBackend`.

use crate::app::{App, Focus, InputMode, Overlay};
use crate::keymap::BINDINGS;
use ratatui::layout::{Constraint, Direction, Layout, Rect};
use ratatui::style::{Modifier, Style};
use ratatui::text::{Line, Span};
use ratatui::widgets::{Block, Borders, Clear, List, ListItem, Paragraph, Wrap};
use rookery_api::{Idea, Summary};

/// List rows show this many tag names.
const ROW_TAGS: usize = 3;

impl App {
    pub fn draw(&mut self, frame: &mut ratatui::Frame) {
        let [panes, status] =
            Layout::vertical([Constraint::Min(1), Constraint::Length(1)]).areas(frame.area());
        let (list_area, detail_area) = if self.detail_hidden {
            (panes, None)
        } else {
            let direction = if self.stacked {
                Direction::Vertical
            } else {
                Direction::Horizontal
            };
            let [a, b] = Layout::default()
                .direction(direction)
                .constraints([Constraint::Percentage(40), Constraint::Percentage(60)])
                .areas(panes);
            (a, Some(b))
        };
        self.draw_list(frame, list_area);
        if let Some(area) = detail_area {
            self.draw_detail(frame, area);
        }
        frame.render_widget(Paragraph::new(self.status_line()), status);
        if self.overlay == Overlay::Help {
            draw_help(frame, panes);
        }
    }

    fn pane_block(&self, title: &str, pane: Focus) -> Block<'static> {
        let style = if self.focus == pane {
            Style::new().add_modifier(Modifier::BOLD)
        } else {
            Style::new().add_modifier(Modifier::DIM)
        };
        Block::new()
            .borders(Borders::TOP)
            .title(Span::styled(format!(" {title} "), style))
    }

    fn draw_list(&mut self, frame: &mut ratatui::Frame, area: Rect) {
        let items: Vec<ListItem> = self
            .rows
            .iter()
            .map(|&i| ListItem::new(row_line(&self.summaries[i])))
            .collect();
        let list = List::new(items)
            .block(self.pane_block("ideas", Focus::List))
            .highlight_style(Style::new().add_modifier(Modifier::REVERSED));
        frame.render_stateful_widget(list, area, &mut self.list);
    }

    fn draw_detail(&mut self, frame: &mut ratatui::Frame, area: Rect) {
        let lines = match (self.selected(), self.detail()) {
            (None, _) => vec![Line::from("no idea selected")],
            (Some(_), None) => vec![Line::from("loading…")],
            (Some(_), Some(Err(e))) => vec![Line::from(format!("could not read: {e}"))],
            (Some(_), Some(Ok(idea))) => detail_lines(idea),
        };
        let mut lines = lines;
        if let Some(file) = self.selected_file() {
            lines.insert(
                0,
                Line::from(vec![
                    Span::styled(
                        format!("{:<9}", "file"),
                        Style::new().add_modifier(Modifier::BOLD),
                    ),
                    Span::raw(file.display().to_string()),
                ]),
            );
        }
        let last = u16::try_from(lines.len().saturating_sub(1)).unwrap_or(u16::MAX);
        self.detail_scroll = self.detail_scroll.min(last);
        let paragraph = Paragraph::new(lines)
            .block(self.pane_block("details", Focus::Detail))
            .wrap(Wrap { trim: false })
            .scroll((self.detail_scroll, 0));
        frame.render_widget(paragraph, area);
    }

    fn status_line(&self) -> Line<'static> {
        if self.input_mode == InputMode::Search {
            return Line::from(format!("/{}", self.search));
        }
        if let Some(flash) = &self.flash {
            return Line::from(flash.clone());
        }
        let mut text = String::new();
        if !self.origin.is_empty() {
            text.push_str(&format!("{} · ", self.origin));
        }
        let (shown, of) = match self.total {
            Some(total) => (self.summaries.len(), total),
            None => (self.rows.len(), self.summaries.len()),
        };
        text.push_str(&format!("{shown}/{of} ideas · {}", self.order.label()));
        if self.stats.skipped > 0 {
            text.push_str(&format!(" · {} skipped", self.stats.skipped));
        }
        if self.stats.duplicates > 0 {
            text.push_str(&format!(" · {} duplicates", self.stats.duplicates));
        }
        if let Some(at) = self.loaded_at {
            text.push_str(&format!(" · loaded {}", clock(at)));
        }
        if let Some(at) = self.checked_at {
            text.push_str(&format!(" · checked {}", clock(at)));
        }
        if let Some(error) = &self.load_error {
            text.push_str(&format!(" · reload failed: {error}"));
        }
        if !self.search.is_empty() {
            text.push_str(&format!(" · /{}", self.search));
        }
        text.push_str(" · ? help");
        Line::from(text)
    }
}

/// `HH:MM:SS` UTC; the standard library has no local time zone.
fn clock(at: std::time::SystemTime) -> String {
    let secs = at
        .duration_since(std::time::UNIX_EPOCH)
        .map_or(0, |d| d.as_secs())
        % 86_400;
    format!("{:02}:{:02}:{:02}Z", secs / 3600, secs / 60 % 60, secs % 60)
}

fn row_line(s: &Summary) -> Line<'static> {
    let title = s.title.clone().unwrap_or_else(|| s.name.clone());
    let date: String = s
        .created
        .as_deref()
        .unwrap_or("")
        .chars()
        .take(10)
        .collect();
    let tags = s
        .tags
        .iter()
        .take(ROW_TAGS)
        .map(String::as_str)
        .collect::<Vec<_>>()
        .join(" ");
    Line::from(vec![
        Span::raw(title),
        Span::raw("  "),
        Span::styled(date, Style::new().add_modifier(Modifier::DIM)),
        Span::raw("  "),
        Span::styled(tags, Style::new().add_modifier(Modifier::ITALIC)),
    ])
}

fn detail_lines(idea: &Idea) -> Vec<Line<'static>> {
    let bold = Style::new().add_modifier(Modifier::BOLD);
    let field = |label: &str, value: String| {
        Line::from(vec![
            Span::styled(format!("{label:<9}"), bold),
            Span::raw(value),
        ])
    };
    let mut lines = vec![
        field("name", idea.name.clone()),
        field("title", idea.title.clone().unwrap_or_default()),
        field("created", idea.created.clone().unwrap_or_default()),
        field("href", idea.href.clone().unwrap_or_default()),
    ];
    if !idea.from.is_empty() {
        lines.push(field("from", idea.from.join(", ")));
    }
    if !idea.descends.is_empty() {
        lines.push(field("descends", idea.descends.join(", ")));
    }
    if !idea.tags.is_empty() {
        lines.push(Line::default());
        lines.push(Line::styled("tags", bold));
        for (name, value) in &idea.tags {
            lines.push(Line::from(if value.is_null() {
                format!("  {name}")
            } else {
                format!("  {name}: {value}")
            }));
        }
    }
    if let Some(data) = idea.data.as_ref().filter(|d| !d.is_null()) {
        lines.push(Line::default());
        lines.push(Line::styled("data", bold));
        let pretty = serde_json::to_string_pretty(data).unwrap_or_default();
        lines.extend(pretty.lines().map(|l| Line::from(format!("  {l}"))));
    }
    lines
}

fn draw_help(frame: &mut ratatui::Frame, area: Rect) {
    let key_width = BINDINGS
        .iter()
        .map(|(keys, _)| keys.chars().count())
        .max()
        .unwrap_or(0);
    let lines: Vec<Line> = BINDINGS
        .iter()
        .map(|(keys, effect)| {
            Line::from(vec![
                Span::styled(
                    format!("{keys:<key_width$}   "),
                    Style::new().add_modifier(Modifier::BOLD),
                ),
                Span::raw(*effect),
            ])
        })
        .collect();
    let width = area.width.min(90);
    let rows = u16::try_from(lines.len()).unwrap_or(u16::MAX);
    // Wrapped descriptions take extra rows; 8 covers the long `/` line at narrow widths.
    let height = area.height.min(rows.saturating_add(8));
    let panel = Rect::new(
        area.x + (area.width - width) / 2,
        area.y + (area.height - height) / 2,
        width,
        height,
    );
    frame.render_widget(Clear, panel);
    frame.render_widget(
        Paragraph::new(lines)
            .wrap(Wrap { trim: false })
            .block(Block::bordered().title(" keys ")),
        panel,
    );
}

#[cfg(test)]
mod tests {
    use crate::app::tests::fixture_app;
    use ratatui::Terminal;
    use ratatui::backend::TestBackend;

    fn screen(app: &mut crate::app::App) -> String {
        let mut terminal = Terminal::new(TestBackend::new(110, 34)).unwrap();
        terminal.draw(|f| app.draw(f)).unwrap();
        let buffer = terminal.backend().buffer();
        let width = usize::from(buffer.area.width);
        buffer
            .content
            .chunks(width)
            .map(|row| row.iter().map(|c| c.symbol()).collect::<String>())
            .collect::<Vec<_>>()
            .join("\n")
    }

    #[test]
    fn the_list_shows_titles_and_the_details_load_after_a_draw() {
        let (mut app, _) = fixture_app();
        let first = screen(&mut app);
        assert!(first.contains("Media archaeology"), "{first}");
        assert!(
            first.contains("untitled-draft"),
            "a titleless idea shows its name"
        );
        assert!(first.contains("loading…"));
        assert!(first.contains("6/6 ideas"));
        app.ensure_detail();
        let loaded = screen(&mut app);
        assert!(
            loaded.contains("rookery/attention-economy.html"),
            "{loaded}"
        );
        assert!(!loaded.contains("loading…"));
    }

    #[test]
    fn the_status_line_names_the_source_and_its_counts() {
        use crate::source::{Load, Stats};
        let (mut app, _) = fixture_app();
        app.origin = "some/dir".into();
        app.apply_load(Load {
            summaries: app.summaries.clone(),
            stats: Stats {
                skipped: 2,
                duplicates: 1,
            },
            loaded_at: std::time::SystemTime::UNIX_EPOCH,
            files: Default::default(),
            changed: Vec::new(),
        });
        app.apply_error("boom".into());
        let text = screen(&mut app);
        assert!(text.contains("some/dir · 6/6 ideas"), "{text}");
        assert!(
            text.contains("2 skipped · 1 duplicates · loaded 00:00:00Z"),
            "{text}"
        );
        assert!(text.contains("reload failed: boom"), "{text}");
    }

    #[test]
    fn data_shows_as_pretty_json() {
        let (mut app, _) = fixture_app();
        app.select_next();
        app.select_next();
        app.ensure_detail();
        let text = screen(&mut app);
        assert!(text.contains("\"room\": \"Bobst LL1\""), "{text}");
        assert!(text.contains("course-term: \"2026-fall\""), "{text}");
    }

    #[test]
    fn the_help_panel_lists_the_bindings() {
        let (mut app, _) = fixture_app();
        assert!(!screen(&mut app).contains("show or hide this panel"));
        app.toggle_help();
        let text = screen(&mut app);
        assert!(text.contains("show or hide this panel"), "{text}");
        assert!(text.contains("cycle order"), "{text}");
    }

    #[test]
    fn a_search_host_shows_shown_over_total() {
        let (mut app, _) = fixture_app();
        app.total = Some(450);
        app.checked_at = Some(std::time::SystemTime::UNIX_EPOCH);
        let text = screen(&mut app);
        assert!(text.contains("6/450 ideas"), "{text}");
        assert!(text.contains("checked 00:00:00Z"), "{text}");
    }
}
