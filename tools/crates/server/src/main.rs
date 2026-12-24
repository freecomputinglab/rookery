//! `rookery-server <path>`: serves a built rookery site, or a directory of
//! loose idea files, with the JSON API and its search endpoint. The served
//! ideas are reloaded once a second when they change.

mod app;

use anyhow::{Context, Result};
use app::{AppState, Root};
use axum::extract::Request;
use axum::middleware::{self, Next};
use axum::response::Response;
use clap::Parser;
use std::net::SocketAddr;
use std::path::PathBuf;
use std::time::{Duration, Instant};

/// How often the served path is checked for changes. A site is re-read only
/// when its `index.json` changes; a loose directory is re-read every tick.
const RELOAD_INTERVAL: Duration = Duration::from_secs(1);

#[derive(Parser)]
#[command(version, about)]
struct Args {
    /// A built site (containing `rookery/api/index.json`) or a directory of
    /// loose idea JSON files.
    path: PathBuf,
    /// Address to listen on. Loopback unless given explicitly.
    #[arg(long, default_value = "127.0.0.1:7878")]
    bind: SocketAddr,
}

#[tokio::main]
async fn main() -> Result<()> {
    let args = Args::parse();
    let root = Root::detect(&args.path)?;
    let state = AppState::new(root)?;
    eprintln!(
        "rookery-server: {} ideas from {}",
        state.snapshot().len(),
        args.path.display()
    );

    let watched = state.clone();
    std::thread::spawn(move || {
        loop {
            std::thread::sleep(RELOAD_INTERVAL);
            match watched.reload() {
                Ok(Some(n)) if matches!(watched.root(), Root::Site(_)) => {
                    eprintln!("rookery-server: reloaded, {n} ideas");
                }
                Ok(_) => {}
                Err(e) => eprintln!("rookery-server: reload failed, keeping the last load: {e:#}"),
            }
        }
    });

    let app = app::router(state).layer(middleware::from_fn(log));
    let listener = tokio::net::TcpListener::bind(args.bind)
        .await
        .with_context(|| format!("binding {}", args.bind))?;
    eprintln!("rookery-server: listening on http://{}/", args.bind);
    axum::serve(listener, app).await?;
    Ok(())
}

async fn log(req: Request, next: Next) -> Response {
    let method = req.method().clone();
    let uri = req.uri().clone();
    let start = Instant::now();
    let res = next.run(req).await;
    eprintln!(
        "{method} {uri} {} {:.1}ms",
        res.status().as_u16(),
        start.elapsed().as_secs_f64() * 1000.0
    );
    res
}
