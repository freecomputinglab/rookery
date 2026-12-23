use std::process::ExitCode;

use clap::Parser;

mod cli;
mod registry;

#[tokio::main]
async fn main() -> ExitCode {
    match run().await {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("error: {e}");
            ExitCode::FAILURE
        }
    }
}

async fn run() -> anyhow::Result<()> {
    let cli = cli::Cli::parse();
    let registry = registry::build(cli.mock);
    cli::run_command(cli.command, &registry, &mut std::io::stdout().lock()).await
}
