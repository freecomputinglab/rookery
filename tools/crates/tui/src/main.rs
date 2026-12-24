//! `rookery-tui <path or url>`: a read-only terminal viewer over a rookery
//! JSON API export, a directory of loose serialized ideas, or a site serving
//! the API over HTTP. A background thread polls the source; the viewer reads
//! each idea's full file only when the details pane first shows it.

mod app;
mod http;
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
use ratatui::crossterm::event::{self, Event as Input};
use ratatui::prelude::CrosstermBackend;
use source::{Dir, Event, Loader, Local, Source};
use std::io::{IsTerminal, Write, stdout};
use std::path::Path;
use std::sync::mpsc::Receiver;
use std::time::{Duration, Instant};

/// How long the loop waits for input before looking for other work; short
/// enough that keys feel instant, long enough that an idle viewer is not spinning.
const POLL_INTERVAL: std::time::Duration = std::time::Duration::from_millis(100);

#[derive(Parser)]
#[command(version, about)]
struct Args {
    /// A site build directory containing `rookery/api/`, that `api` directory,
    /// a directory of loose idea `*.json` files, or an `http(s)://` site URL.
    path: String,
    /// Seconds between polls. By default 1 for a local path or a loopback
    /// host, 30 for any other host, which is never polled more often than
    /// every 5.
    #[arg(long, value_name = "SECS")]
    interval: Option<f64>,
}

/// Opens the source `args` names and reads its first list.
fn open(args: &Args) -> Result<(Box<dyn Source>, Event, Receiver<Event>)> {
    if http::is_url(&args.path) {
        let api = http::api_base(&args.path)?;
        let interval = http::poll_interval(&api, args.interval);
        let client = http::Client::new(api, Box::new(http::Reqwest::new()?));
        let (worker, first) = http::Worker::connect(client)?;
        let (source, events) = worker.spawn(interval).context("starting the HTTP thread")?;
        return Ok((Box::new(source), first, events));
    }
    let path = Path::new(&args.path);
    let (source, mut loader): (Box<dyn Source>, Loader) = if source::is_loose_dir(path) {
        (Box::new(Dir::new(path)), Loader::dir(path))
    } else {
        (Box::new(Local::new(path)), Loader::export(path))
    };
    let first = loader.poll()?.context("the source loaded nothing")?;
    let interval = args.interval.map_or(source::REFRESH_INTERVAL, |s| {
        Duration::from_secs_f64(s.max(0.1))
    });
    let events = source::spawn(loader, interval).context("starting the refresh thread")?;
    Ok((source, Event::Load(Ok(first)), events))
}

fn main() -> Result<()> {
    let args = Args::parse();
    let (source, first, refreshes) = open(&args)?;
    if !stdout().is_terminal() {
        anyhow::bail!("rookery-tui needs a terminal on stdout, not a pipe or a file");
    }
    let mut app = App::new(source, Vec::new());
    app.origin = args.path.clone();
    app.apply_event(first);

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
/// and draws again, then waits for a key or an event.
fn run(
    terminal: &mut Terminal<CrosstermBackend<std::io::Stdout>>,
    app: &mut App,
    refreshes: &Receiver<Event>,
) -> std::io::Result<()> {
    loop {
        terminal.draw(|f| app.draw(f))?;
        if app.ensure_detail() {
            terminal.draw(|f| app.draw(f))?;
        }
        loop {
            let mut refreshed = false;
            while let Ok(event) = refreshes.try_recv() {
                app.apply_event(event);
                refreshed = true;
            }
            app.tick(Instant::now());
            if refreshed {
                break;
            }
            if !event::poll(POLL_INTERVAL)? {
                continue;
            }
            match event::read()? {
                Input::Key(key) => match app.handle_key(key) {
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
                Input::Resize(..) => {}
                _ => continue,
            }
            break;
        }
    }
}
