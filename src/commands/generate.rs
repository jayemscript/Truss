use std::{fs, io::Write, path::PathBuf};

use anyhow::{Context, Result, bail};

use crate::validation::module_name;

const MODULES_START: &str = "// truss:modules:start";
const MODULES_END: &str = "// truss:modules:end";
const REGISTRATION_START: &str = "// truss:registrations:start";
const REGISTRATION_END: &str = "// truss:registrations:end";

/// Generate module files before adding them to the marked registration sections.
pub fn module(name: &str) -> Result<()> {
    let name = module_name(name)?;
    let root = PathBuf::from(".");
    let cargo_toml = root.join("Cargo.toml");
    let modules_file = root.join("src/modules/mod.rs");
    if !cargo_toml.is_file() || !modules_file.is_file() {
        bail!(
            "module generation requires a Truss modular application. Run this command from a generated modular app directory"
        );
    }
    let manifest = fs::read_to_string(&cargo_toml)?;
    if !manifest.contains("truss-rs") {
        bail!(
            "this project does not depend on truss-rs. Module generation is only supported in a Truss modular application"
        );
    }
    let registration_source = fs::read_to_string(&modules_file)
        .with_context(|| format!("reading {}", modules_file.display()))?;
    let module_registration = format!("pub mod {};", name.rust_name);
    let module_section = insert_registration(
        &registration_source,
        MODULES_START,
        MODULES_END,
        &module_registration,
    )?;
    let registration = format!(
        "let {0}_service = Arc::new({1}::service::{2}Service::default());\n    builder = builder.module({1}::{2}Module::new({0}_service));",
        name.rust_name, name.rust_name, name.type_name
    );
    let updated_source = insert_registration(
        &module_section,
        REGISTRATION_START,
        REGISTRATION_END,
        &registration,
    )?;

    let module_dir = root.join("src/modules").join(&name.rust_name);
    if module_dir.exists() {
        bail!(
            "module '{}' already exists at {}",
            name.rust_name,
            module_dir.display()
        );
    }
    fs::create_dir_all(&module_dir)?;
    let files = [
        ("mod.rs", module_template(&name)),
        ("controller.rs", controller_template(&name)),
        ("service.rs", service_template(&name)),
    ];
    let write_result = (|| -> Result<()> {
        for (file, content) in files {
            fs::write(module_dir.join(file), content)
                .with_context(|| format!("writing module file {file}"))?;
        }
        replace_atomically(&modules_file, &updated_source)?;
        Ok(())
    })();
    if let Err(error) = write_result {
        let _ = fs::remove_dir_all(&module_dir);
        return Err(error);
    }
    println!(
        "Created feature module '{}' at {}",
        name.rust_name,
        module_dir.display()
    );
    Ok(())
}

fn insert_registration(source: &str, start: &str, end: &str, value: &str) -> Result<String> {
    if source.matches(start).count() != 1 || source.matches(end).count() != 1 {
        bail!(
            "generated registration sections are missing or duplicated. Restore the marked sections in src/modules/mod.rs before retrying"
        );
    }
    let start_index = source.find(start).unwrap() + start.len();
    let end_index = source.find(end).unwrap();
    if start_index > end_index {
        bail!("generated registration section markers are out of order in src/modules/mod.rs");
    }
    let existing = &source[start_index..end_index];
    if existing.contains(value) {
        bail!("the requested module registration already exists");
    }
    let mut updated = String::with_capacity(source.len() + value.len() + 1);
    updated.push_str(&source[..end_index]);
    updated.push('\n');
    updated.push_str(value);
    updated.push_str(&source[end_index..]);
    Ok(updated)
}

fn replace_atomically(path: &std::path::Path, contents: &str) -> Result<()> {
    let temp = path.with_extension("truss-tmp");
    let backup = path.with_extension("truss-backup");
    if backup.exists() {
        if !path.exists() {
            // Restore the original if a previous process stopped mid-rename.
            fs::rename(&backup, path).context("restoring interrupted module registrations")?;
        } else if fs::read_to_string(path)? == contents {
            let _ = fs::remove_file(&backup);
        } else {
            bail!(
                "a module registration backup exists beside a changed source file; inspect the .truss-backup file before retrying"
            );
        }
    }
    if temp.exists() {
        fs::remove_file(&temp).context("removing an incomplete module registration file")?;
    }
    let mut file = fs::File::create(&temp)?;
    if let Err(error) = file
        .write_all(contents.as_bytes())
        .and_then(|()| file.sync_all())
    {
        let _ = fs::remove_file(&temp);
        return Err(error).context("writing updated module registrations");
    }
    fs::rename(path, &backup).context("saving existing module registrations")?;
    match fs::rename(&temp, path) {
        Ok(()) => {
            let _ = fs::remove_file(backup);
            Ok(())
        }
        Err(error) => {
            let _ = fs::rename(&backup, path);
            let _ = fs::remove_file(&temp);
            Err(error).context("installing updated module registrations")
        }
    }
}

fn module_template(name: &crate::validation::ModuleName) -> String {
    format!(
        "pub mod controller;\npub mod service;\n\nuse std::sync::Arc;\nuse truss::prelude::*;\nuse self::service::{}Service;\n\npub struct {}Module {{\n    service: Arc<{}Service>,\n}}\n\nimpl {}Module {{\n    pub fn new(service: Arc<{}Service>) -> Self {{ Self {{ service }} }}\n}}\n\nimpl Module for {}Module {{\n    fn metadata(&self) -> ModuleMetadata {{ ModuleMetadata::new(\"{}\").import(\"health\").export::<{}Service>() }}\n}}\n\nimpl HttpModule for {}Module {{\n    fn controllers(&self) -> Vec<Controller> {{ vec![controller::controller(Arc::clone(&self.service))] }}\n}}\n",
        name.type_name,
        name.type_name,
        name.type_name,
        name.type_name,
        name.type_name,
        name.type_name,
        name.rust_name,
        name.type_name,
        name.type_name
    )
}

fn controller_template(name: &crate::validation::ModuleName) -> String {
    format!(
        "use std::sync::Arc;\nuse truss::http::axum::routing::get;\nuse truss::prelude::Controller;\nuse super::service::{}Service;\n\npub fn controller(service: Arc<{}Service>) -> Controller {{\n    Controller::new(\"{}\").get(\"/\", get(move || {{\n        let service = Arc::clone(&service);\n        async move {{ service.message() }}\n    }}))\n}}\n",
        name.type_name, name.type_name, name.http_path
    )
}

fn service_template(name: &crate::validation::ModuleName) -> String {
    format!(
        "#[derive(Clone, Default)]\npub struct {}Service;\n\nimpl {}Service {{\n    pub fn message(&self) -> &'static str {{ \"{} module\" }}\n}}\n",
        name.type_name, name.type_name, name.rust_name
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;

    #[test]
    fn only_updates_registration_sections() {
        let source = format!(
            "pub mod health;\n{MODULES_START}\n{MODULES_END}\n{REGISTRATION_START}\n{REGISTRATION_END}\n// user code"
        );
        let changed =
            insert_registration(&source, MODULES_START, MODULES_END, "pub mod messages;").unwrap();
        let changed = insert_registration(
            &changed,
            REGISTRATION_START,
            REGISTRATION_END,
            "builder = builder.module(messages);",
        )
        .unwrap();
        assert!(changed.ends_with("// user code"));
        assert!(changed.contains("pub mod health;\n"));
        assert!(changed.contains("pub mod messages;"));
    }

    #[test]
    fn rejects_malformed_registration_markers() {
        assert!(insert_registration("no markers", MODULES_START, MODULES_END, "x").is_err());
    }

    #[test]
    fn restores_source_after_interrupted_registration_write() {
        let temp = tempfile::tempdir().unwrap();
        let path = temp.path().join("mod.rs");
        let backup = path.with_extension("truss-backup");
        fs::write(&backup, "original").unwrap();

        replace_atomically(&path, "updated").unwrap();

        assert_eq!(fs::read_to_string(path).unwrap(), "updated");
        assert!(!backup.exists());
    }
}
