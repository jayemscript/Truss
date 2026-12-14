use anyhow::{Context, Result, bail};
use clap::{CommandFactory, Parser, Subcommand};
use std::{
    fs,
    path::{Path, PathBuf},
    process::Command,
};

#[derive(Parser)]
#[command(name = "truss", version, about = "Generate a Rust backend application")]
struct Cli {
    #[command(subcommand)]
    command: Option<Commands>,
}

#[derive(Subcommand)]
enum Commands {
    New {
        app: String,
        #[arg(long)]
        run: bool,
    },
}

fn main() {
    if let Err(error) = execute(Cli::parse()) {
        eprintln!("Error: {error:#}");
        std::process::exit(1);
    }
}

fn execute(cli: Cli) -> Result<()> {
    match cli.command {
        None => {
            Cli::command().print_help()?;
            Ok(())
        }
        Some(Commands::New { app, run }) => {
            let destination = generate(&app, Path::new("."))?;
            println!(
                "Created {}\n\nNext steps:\n  cd {}\n  cargo run\n\nHealth endpoint:\n  http://127.0.0.1:3000/health",
                destination.display(),
                app
            );
            if run {
                let status = Command::new("cargo")
                    .arg("run")
                    .current_dir(&destination)
                    .status()
                    .context("Could not start Cargo. Install Rust and Cargo, then try again")?;
                if !status.success() {
                    bail!("application exited with {status}");
                }
            }
            Ok(())
        }
    }
}

fn validate_name(name: &str) -> Result<()> {
    let mut chars = name.chars();
    let Some(first) = chars.next() else {
        bail!("project name cannot be empty");
    };
    if !first.is_ascii_alphabetic()
        || !chars.all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
    {
        bail!(
            "invalid project name '{name}'. Use an ASCII letter first, followed by letters, numbers, '-' or '_'"
        );
    }
    let device = name.to_ascii_uppercase();
    if matches!(
        device.as_str(),
        "CON"
            | "PRN"
            | "AUX"
            | "NUL"
            | "COM1"
            | "COM2"
            | "COM3"
            | "COM4"
            | "COM5"
            | "COM6"
            | "COM7"
            | "COM8"
            | "COM9"
            | "LPT1"
            | "LPT2"
            | "LPT3"
            | "LPT4"
            | "LPT5"
            | "LPT6"
            | "LPT7"
            | "LPT8"
            | "LPT9"
    ) {
        bail!("'{name}' is reserved on Windows");
    }
    Ok(())
}

fn generate(name: &str, base: &Path) -> Result<PathBuf> {
    validate_name(name)?;
    let destination = base.join(name);
    if destination.exists()
        && (!destination.is_dir() || fs::read_dir(&destination)?.next().is_some())
    {
        bail!(
            "destination '{}' already exists and is not empty",
            destination.display()
        );
    }
    fs::create_dir_all(destination.join("src"))
        .with_context(|| format!("creating {}", destination.display()))?;
    let files = [
        (
            "Cargo.toml",
            include_str!("templates/starter/Cargo.toml.in").replace("{{project_name}}", name),
        ),
        (
            "src/main.rs",
            include_str!("templates/starter/src/main.rs.in").to_owned(),
        ),
        (
            "src/routes.rs",
            include_str!("templates/starter/src/routes.rs.in").to_owned(),
        ),
        (
            ".gitignore",
            include_str!("templates/starter/gitignore.in").to_owned(),
        ),
        (
            "README.md",
            include_str!("templates/starter/README.md.in").replace("{{project_name}}", name),
        ),
        (
            "Makefile",
            include_str!("templates/starter/Makefile.in").to_owned(),
        ),
    ];
    for (relative, contents) in files {
        let path = destination.join(relative);
        fs::write(&path, contents).with_context(|| format!("writing {}", path.display()))?;
    }
    Ok(destination)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn validates_names() {
        assert!(validate_name("my-app").is_ok());
        assert!(validate_name("../oops").is_err());
        assert!(validate_name("CON").is_err());
    }
    #[test]
    fn protects_nonempty_destinations() {
        let temp = tempfile::tempdir().unwrap();
        let dir = temp.path().join("app");
        fs::create_dir(&dir).unwrap();
        fs::write(dir.join("keep"), "safe").unwrap();
        assert!(generate("app", temp.path()).is_err());
        assert_eq!(fs::read_to_string(dir.join("keep")).unwrap(), "safe");
    }
}
