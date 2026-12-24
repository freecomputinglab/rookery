//! Key handling: every binding `keymap::BINDINGS` lists, as methods over
//! [`App`], so none needs a real terminal to exercise.

use crate::app::{App, Focus, InputMode, Overlay};
use ratatui::crossterm::event::{KeyCode, KeyEvent, KeyEventKind, KeyModifiers};

/// What the event loop does after a key.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Flow {
    Continue,
    Quit,
    /// Put this text on the clipboard; only the event loop writes to the terminal.
    Copy(String),
}

impl App {
    /// Applies one key press. Release and repeat events are ignored, since
    /// some platforms report both and every binding would fire twice. `q` and
    /// Ctrl-C quit; Esc closes the help panel, else clears the search, else
    /// quits. The help panel is a reference card, not a modal: every other
    /// key keeps working while it is up.
    pub fn handle_key(&mut self, key: KeyEvent) -> Flow {
        if key.kind != KeyEventKind::Press {
            return Flow::Continue;
        }
        self.flash = None;
        if self.input_mode == InputMode::Search {
            return self.search_key(key);
        }
        let ctrl = key.modifiers.contains(KeyModifiers::CONTROL);
        match key.code {
            KeyCode::Char('q') => return Flow::Quit,
            KeyCode::Char('c') if ctrl => return Flow::Quit,
            KeyCode::Esc if self.overlay == Overlay::Help => self.toggle_help(),
            KeyCode::Esc if !self.search.is_empty() => {
                self.search.clear();
                self.search_edited();
            }
            KeyCode::Esc => return Flow::Quit,
            KeyCode::Up | KeyCode::Char('k') => match self.focus {
                Focus::List => self.select_previous(),
                Focus::Detail => self.scroll_detail_up(),
            },
            KeyCode::Down | KeyCode::Char('j') => match self.focus {
                Focus::List => self.select_next(),
                Focus::Detail => self.scroll_detail_down(),
            },
            KeyCode::Left => self.focus_list(),
            KeyCode::Char('g') | KeyCode::Home => self.select_first(),
            KeyCode::Char('G') | KeyCode::End => self.select_last(),
            KeyCode::Right | KeyCode::Char('l') => self.focus_detail(),
            KeyCode::Char('h') | KeyCode::Enter => self.toggle_detail(),
            KeyCode::Tab => self.toggle_focus(),
            KeyCode::Char('o') => self.toggle_orientation(),
            KeyCode::Char('s') => self.cycle_order(),
            KeyCode::Char('y') => {
                if let Some(s) = self.selected() {
                    return Flow::Copy(s.name.clone());
                }
            }
            KeyCode::Char('/') => self.input_mode = InputMode::Search,
            KeyCode::Char('?') => self.toggle_help(),
            KeyCode::Char('R') => self.reload(),
            _ => {}
        }
        Flow::Continue
    }

    /// While the search is being typed: printable characters (`q` included)
    /// append and re-filter, Backspace deletes, Enter keeps the text, Esc
    /// clears it, Ctrl-C quits.
    fn search_key(&mut self, key: KeyEvent) -> Flow {
        let ctrl = key.modifiers.contains(KeyModifiers::CONTROL);
        match key.code {
            KeyCode::Char('c') if ctrl => return Flow::Quit,
            KeyCode::Char(c) if !ctrl => {
                self.search.push(c);
                self.search_edited();
            }
            KeyCode::Backspace => {
                self.search.pop();
                self.search_edited();
            }
            KeyCode::Enter => self.input_mode = InputMode::Normal,
            KeyCode::Esc => {
                self.search.clear();
                self.input_mode = InputMode::Normal;
                self.search_edited();
            }
            _ => {}
        }
        Flow::Continue
    }
}

/// The OSC 52 escape that asks the terminal to put `text` on the clipboard.
pub fn osc52(text: &str) -> String {
    format!("\x1b]52;c;{}\x07", base64(text.as_bytes()))
}

/// Standard base64 (RFC 4648, `=` padded); OSC 52 is its only caller.
fn base64(bytes: &[u8]) -> String {
    const ALPHABET: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::with_capacity(bytes.len().div_ceil(3) * 4);
    for chunk in bytes.chunks(3) {
        let b1 = chunk.get(1).copied().unwrap_or(0);
        let b2 = chunk.get(2).copied().unwrap_or(0);
        let n = (u32::from(chunk[0]) << 16) | (u32::from(b1) << 8) | u32::from(b2);
        for i in 0..4 {
            if i <= chunk.len() {
                out.push(char::from(ALPHABET[((n >> (18 - 6 * i)) & 63) as usize]));
            } else {
                out.push('=');
            }
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::app::tests::fixture_app;

    fn key(code: KeyCode) -> KeyEvent {
        KeyEvent::new(code, KeyModifiers::NONE)
    }

    fn typed(app: &mut App, text: &str) -> Flow {
        let mut flow = Flow::Continue;
        for c in text.chars() {
            flow = app.handle_key(key(KeyCode::Char(c)));
        }
        flow
    }

    #[test]
    fn slash_enters_search_and_typing_filters_live() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('/')));
        assert_eq!(app.input_mode, InputMode::Search);
        typed(&mut app, "+school");
        assert_eq!(app.search, "+school");
        assert_eq!(app.rows.len(), 3);
        typed(&mut app, " !+school-nyu");
        assert_eq!(app.rows.len(), 1);
        assert_eq!(app.selected().unwrap().name, "media-archaeology");
    }

    #[test]
    fn a_q_typed_in_search_does_not_quit() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('/')));
        assert_eq!(typed(&mut app, "q"), Flow::Continue);
        assert_eq!(app.search, "q");
    }

    #[test]
    fn ctrl_c_quits_from_search() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('/')));
        let flow = app.handle_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));
        assert_eq!(flow, Flow::Quit);
    }

    #[test]
    fn esc_in_search_clears_and_returns() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('/')));
        typed(&mut app, "zzz");
        assert!(app.rows.is_empty());
        app.handle_key(key(KeyCode::Esc));
        assert_eq!(app.input_mode, InputMode::Normal);
        assert!(app.search.is_empty());
        assert_eq!(app.rows.len(), 6);
    }

    #[test]
    fn enter_keeps_the_search_and_esc_then_clears_it_before_quitting() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('/')));
        typed(&mut app, "media");
        app.handle_key(key(KeyCode::Enter));
        assert_eq!(app.input_mode, InputMode::Normal);
        assert_eq!(app.search, "media");
        assert_eq!(app.handle_key(key(KeyCode::Esc)), Flow::Continue);
        assert!(app.search.is_empty());
        assert_eq!(app.handle_key(key(KeyCode::Esc)), Flow::Quit);
    }

    #[test]
    fn question_mark_toggles_help_and_esc_closes_it_first() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('?')));
        assert_eq!(app.overlay, Overlay::Help);
        app.handle_key(key(KeyCode::Char('?')));
        assert_eq!(app.overlay, Overlay::None);
        app.handle_key(key(KeyCode::Char('?')));
        assert_eq!(app.handle_key(key(KeyCode::Esc)), Flow::Continue);
        assert_eq!(app.overlay, Overlay::None);
    }

    #[test]
    fn q_quits() {
        let (mut app, _) = fixture_app();
        assert_eq!(app.handle_key(key(KeyCode::Char('q'))), Flow::Quit);
    }

    #[test]
    fn g_and_shift_g_jump_to_the_ends_and_j_k_move() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('G')));
        assert_eq!(app.list.selected(), Some(5));
        app.handle_key(key(KeyCode::Char('j')));
        assert_eq!(app.list.selected(), Some(5));
        app.handle_key(key(KeyCode::Char('k')));
        assert_eq!(app.list.selected(), Some(4));
        app.handle_key(key(KeyCode::Home));
        assert_eq!(app.list.selected(), Some(0));
    }

    #[test]
    fn j_scrolls_the_details_when_they_have_focus() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('l')));
        assert_eq!(app.focus, Focus::Detail);
        app.handle_key(key(KeyCode::Char('j')));
        assert_eq!(app.detail_scroll, 1);
        assert_eq!(app.list.selected(), Some(0));
        app.handle_key(key(KeyCode::Left));
        assert_eq!(app.focus, Focus::List);
    }

    #[test]
    fn h_hides_the_details_and_l_shows_them_again() {
        let (mut app, _) = fixture_app();
        app.handle_key(key(KeyCode::Char('h')));
        assert!(app.detail_hidden);
        app.handle_key(key(KeyCode::Char('l')));
        assert!(!app.detail_hidden);
        assert_eq!(app.focus, Focus::Detail);
        app.handle_key(key(KeyCode::Tab));
        assert_eq!(app.focus, Focus::List);
    }

    #[test]
    fn y_asks_to_copy_the_selected_name() {
        let (mut app, _) = fixture_app();
        let flow = app.handle_key(key(KeyCode::Char('y')));
        assert_eq!(flow, Flow::Copy("attention-economy".to_string()));
    }

    #[test]
    fn osc52_wraps_rfc_4648_base64() {
        assert_eq!(base64(b"f"), "Zg==");
        assert_eq!(base64(b"fo"), "Zm8=");
        assert_eq!(base64(b"foobar"), "Zm9vYmFy");
        assert_eq!(osc52("foo"), "\x1b]52;c;Zm9v\x07");
    }
}
