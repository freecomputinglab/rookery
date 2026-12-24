//! `rookery-tui <path>`: a read-only terminal viewer over a rookery JSON API
//! export or a directory of loose serialized ideas. A background thread polls
//! the source once a second; the viewer reads each idea's full file only when
//! the details pane first shows it.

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
use source::{Dir, Load, Loader, Local, Source};
use std::io::{IsTerminal, Write, stdout};
use std::path::PathBuf;
use std::sync::mpsc::Receiver;

/// How long the loop waits for input before looking for other work; short
/// enough that keys feel instant, long enough that an idle viewer is not spinning.
const POLL_INTERVAL: std::time::Duration = std::time::Duration::from_millis(100);

#[derive(Parser)]
#[command(version, about)]
struct Args {
    /// A site build directory containing `rookery/api/`, that `api` directory,
    /// or a directory of loose idea `*.json` files.
    path: PathBuf,
}

fn main() -> Result<()> {
    let args = Args::parse();
    let (source, mut loader): (Box<dyn Source>, Loader) = if source::is_loose_dir(&args.path) {
        (Box::new(Dir::new(&args.path)), Loader::dir(&args.path))
    } else {
        (Box::new(Local::new(&args.path)), Loader::export(&args.path))
    };
    let first = loader.poll()?.context("the source loaded nothing")?;
    if !stdout().is_terminal() {
        anyhow::bail!("rookery-tui needs a terminal on stdout, not a pipe or a file");
    }
    let mut app = App::new(source, Vec::new());
    app.origin = args.path.display().to_string();
    app.apply_load(first);
    let refreshes = source::spawn(loader).context("starting the refresh thread")?;

    let guard = terminal::TerminalGuard::new().context("entering the terminal")?;
    let previous = std::panic::take_hook();
    std::panic::set_hook(Box::new(move |info| {
        let _ = terminal::leave();
        previous(info);
    }));
    let outcome = Terminal::new(CrosstermBackend::new(stdout()))
        .and_then(|mut terminal| run(&mut terminal, &mut app, &refreshes));
    drop(guard);
    let _ = std::panic::take_hook();
    Ok(outcome?)
}

/// Draws, reads the selected idea if the details pane still says "loading…"
/// and draws again, then waits for a key.
fn run(
    terminal: &mut Terminal<CrosstermBackend<std::io::Stdout>>,
    app: &mut App,
    refreshes: &Receiver<Result<Load, String>>,
) -> std::io::Result<()> {
    loop {
        terminal.draw(|f| app.draw(f))?;
        if app.ensure_detail() {
            terminal.draw(|f| app.draw(f))?;
        }
        loop {
            let mut refreshed = false;
            while let Ok(result) = refreshes.try_recv() {
                match result {
                    Ok(load) => app.apply_load(load),
                    Err(e) => app.apply_error(e),
                }
                refreshed = true;
            }
            if refreshed {
                break;
            }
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
