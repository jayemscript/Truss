use assert_cmd::Command;

#[test]
fn generates_modular_application_by_default() {
    let temp = tempfile::tempdir().unwrap();
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(temp.path())
        .args(["new", "my-api"])
        .assert()
        .success();
    let app = temp.path().join("my-api");
    for file in [
        "Cargo.toml",
        "src/main.rs",
        "src/app.rs",
        "src/modules/mod.rs",
        "src/modules/health/controller.rs",
        "src/modules/health/service.rs",
    ] {
        assert!(app.join(file).is_file(), "missing {file}");
    }
    let manifest = std::fs::read_to_string(app.join("Cargo.toml")).unwrap();
    assert!(manifest.contains("truss-rs = { version = \"0.2.0\" }"));
    assert!(manifest.contains("version = \"0.1.0\""));
}

#[test]
fn generates_standalone_axum_starter_when_requested() {
    let temp = tempfile::tempdir().unwrap();
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(temp.path())
        .args(["new", "standalone-api", "--standalone"])
        .assert()
        .success();
    let app = temp.path().join("standalone-api");
    assert!(app.join("src/routes.rs").is_file());
    let manifest = std::fs::read_to_string(app.join("Cargo.toml")).unwrap();
    assert!(!manifest.contains("truss-rs"));
}
