use std::{fs, path::Path, process::Command};

use anyhow::{Context, Result, bail};

use crate::validation::project_name;

/// Create either the modular starter or the standalone Axum starter.
pub fn execute(name: &str, standalone: bool, run: bool) -> Result<()> {
    project_name(name)?;
    let destination = Path::new(".").join(name);
    if destination.exists()
        && (!destination.is_dir() || fs::read_dir(&destination)?.next().is_some())
    {
        bail!(
            "destination '{}' already exists and is not empty",
            destination.display()
        );
    }
    if standalone {
        generate_starter(name, &destination)?;
    } else {
        generate_modular(name, &destination)?;
    }
    println!(
        "Created {}\n\nNext steps:\n  cd {}\n  cargo run\n\nHealth endpoint:\n  http://127.0.0.1:3000/health",
        destination.display(),
        name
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

fn generate_starter(name: &str, destination: &Path) -> Result<()> {
    write_files(
        destination,
        [
            (
                "src/main.rs",
                include_str!("../templates/starter/src/main.rs.in").to_owned(),
            ),
            (
                "src/routes.rs",
                include_str!("../templates/starter/src/routes.rs.in").to_owned(),
            ),
            (
                ".gitignore",
                include_str!("../templates/starter/gitignore.in").to_owned(),
            ),
            (
                "README.md",
                include_str!("../templates/starter/README.md.in").replace("{{project_name}}", name),
            ),
            (
                "Makefile",
                include_str!("../templates/starter/Makefile.in").to_owned(),
            ),
            (
                "Cargo.toml",
                include_str!("../templates/starter/Cargo.toml.in")
                    .replace("{{project_name}}", name),
            ),
        ],
    )
}

fn generate_modular(name: &str, destination: &Path) -> Result<()> {
    write_files(
        destination,
        [
            (
                "src/main.rs",
                include_str!("../templates/modular/src/main.rs.in").to_owned(),
            ),
            (
                "src/app.rs",
                include_str!("../templates/modular/src/app.rs.in").to_owned(),
            ),
            (
                "src/modules/mod.rs",
                include_str!("../templates/modular/src/modules/mod.rs.in").to_owned(),
            ),
            (
                "src/modules/health/mod.rs",
                include_str!("../templates/modular/src/modules/health/mod.rs.in").to_owned(),
            ),
            (
                "src/modules/health/controller.rs",
                include_str!("../templates/modular/src/modules/health/controller.rs.in").to_owned(),
            ),
            (
                "src/modules/health/service.rs",
                include_str!("../templates/modular/src/modules/health/service.rs.in").to_owned(),
            ),
            (
                ".gitignore",
                include_str!("../templates/modular/gitignore.in").to_owned(),
            ),
            (
                "README.md",
                include_str!("../templates/modular/README.md.in").replace("{{project_name}}", name),
            ),
            (
                "Makefile",
                include_str!("../templates/modular/Makefile.in").to_owned(),
            ),
            (
                "Cargo.toml",
                include_str!("../templates/modular/Cargo.toml.in")
                    .replace("{{project_name}}", name),
            ),
        ],
    )
}

fn write_files<const N: usize>(destination: &Path, files: [(&str, String); N]) -> Result<()> {
    if destination.exists()
        && (!destination.is_dir() || fs::read_dir(destination)?.next().is_some())
    {
        bail!(
            "destination '{}' already exists and is not empty",
            destination.display()
        );
    }
    fs::create_dir_all(destination)?;
    for (relative, contents) in files {
        let path = destination.join(relative);
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent).with_context(|| format!("creating {}", parent.display()))?;
        }
        fs::write(&path, contents).with_context(|| format!("writing {}", path.display()))?;
    }
    Ok(())
}
