//! `rookery-tui <path>`: a read-only terminal viewer over a rookery JSON API
//! export. It reads `index.json` once at start and each `ideas/<name>.json`
//! only when the details pane first shows that idea.

mod app;
mod input;
mod keymap;
mod render;
mod source;
mod terminal;

use anyhow::{Context, Result};
use app::App;
use clap::Parser;
use input::Flow;
use ratatui::Terminal;
use ratatui::crossterm::event::{self, Event};
use ratatui::prelude::CrosstermBackend;
use source::{Local, Source};
use std::io::{IsTerminal, Write, stdout};
use std::path::PathBuf;

/// How long the loop waits for input before looking for other work; short
/// enough that keys feel instant, long enough that an idle viewer is not spinning.
const POLL_INTERVAL: std::time::Duration = std::time::Duration::from_millis(100);

#[derive(Parser)]
#[command(version, about)]
struct Args {
    /// A site build directory containing `rookery/api/`, or that `api` directory.
    path: PathBuf,
}

fn main() -> Result<()> {
    let args = Args::parse();
    let source = Local::new(&args.path);
    let summaries = source.index()?;
    if !stdout().is_terminal() {
        anyhow::bail!("rookery-tui needs a terminal on stdout, not a pipe or a file");
    }
    let mut app = App::new(Box::new(source), summaries);

    let guard = terminal::TerminalGuard::new().context("entering the terminal")?;
    let previous = std::panic::take_hook();
    std::panic::set_hook(Box::new(move |info| {
        let _ = terminal::leave();
        previous(info);
    }));
    let outcome = Terminal::new(CrosstermBackend::new(stdout()))
        .and_then(|mut terminal| run(&mut terminal, &mut app));
    drop(guard);
    let _ = std::panic::take_hook();
    Ok(outcome?)
}

/// Draws, reads the selected idea if the details pane still says "loading…"
/// and draws again, then waits for a key.
fn run(
    terminal: &mut Terminal<CrosstermBackend<std::io::Stdout>>,
    app: &mut App,
) -> std::io::Result<()> {
    loop {
        terminal.draw(|f| app.draw(f))?;
        if app.ensure_detail() {
            terminal.draw(|f| app.draw(f))?;
        }
        loop {
            if !event::poll(POLL_INTERVAL)? {
                continue;
            }
            match event::read()? {
                Event::Key(key) => match app.handle_key(key) {
                    Flow::Quit => return Ok(()),
                    Flow::Copy(text) => {
                        let mut out = stdout();
                        let result = out
                            .write_all(input::osc52(&text).as_bytes())
                            .and_then(|()| out.flush());
                        app.flash = Some(match result {
                            Ok(()) => format!("copied {text}"),
                            Err(e) => format!("copy failed: {e}"),
                        });
                    }
                    Flow::Continue => {}
                },
                Event::Resize(..) => {}
                _ => continue,
            }
            break;
        }
    }
}
