//! Command-line parser and dispatcher for the `truss-rs` executable.

use anyhow::Result;
use clap::{Parser, Subcommand};

use crate::commands;

#[derive(Parser)]
#[command(
    name = "truss-rs",
    version,
    about = "Generate a modular Rust backend application"
)]
struct Cli {
    #[command(subcommand)]
    command: Option<Command>,
}

#[derive(Subcommand)]
enum Command {
    /// Create a new Truss application.
    New {
        app: String,
        /// Generate the standalone Axum starter instead of the modular app.
        #[arg(long)]
        standalone: bool,
        /// Start the generated application after creation.
        #[arg(long)]
        run: bool,
    },
    /// Generate a feature in the current modular application.
    #[command(alias = "g")]
    Generate {
        #[command(subcommand)]
        command: GenerateCommand,
    },
}

#[derive(Subcommand)]
enum GenerateCommand {
    /// Create and register a module, controller and service.
    Module { name: String },
}

pub fn run() -> Result<()> {
    use clap::CommandFactory;
    let cli = Cli::parse();
    match cli.command {
        Some(Command::New {
            app,
            standalone,
            run,
        }) => commands::new::execute(&app, standalone, run),
        Some(Command::Generate { command }) => match command {
            GenerateCommand::Module { name } => commands::generate::module(&name),
        },
        None => {
            Cli::command().print_help()?;
            Ok(())
        }
    }
}

#[cfg(test)]
mod tests {
    use clap::Parser;

    use super::{Cli, Command};

    #[test]
    fn accepts_run_with_the_standalone_starter() {
        let cli = Cli::try_parse_from(["truss-rs", "new", "sample-api", "--standalone", "--run"])
            .unwrap();
        assert!(matches!(
            cli.command,
            Some(Command::New {
                standalone: true,
                run: true,
                ..
            })
        ));
    }
}
