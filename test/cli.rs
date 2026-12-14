use assert_cmd::Command;
use predicates::prelude::*;

#[test]
fn displays_help_and_version() {
    Command::cargo_bin("truss-rs")
        .unwrap()
        .arg("--help")
        .assert()
        .success()
        .stdout(predicate::str::contains("Usage: truss-rs"))
        .stdout(predicate::str::contains("Generate a modular Rust backend"));
    Command::cargo_bin("truss-rs")
        .unwrap()
        .arg("--version")
        .assert()
        .success()
        .stdout(predicate::str::contains(env!("CARGO_PKG_VERSION")));
}

#[test]
fn generates_project_and_preserves_nonempty_destination() {
    let temp = tempfile::tempdir().unwrap();
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(temp.path())
        .args(["new", "hello-api"])
        .assert()
        .success();
    assert!(temp.path().join("hello-api/src/main.rs").is_file());
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(temp.path())
        .args(["new", "hello-api"])
        .assert()
        .failure();
    assert!(temp.path().join("hello-api/src/main.rs").is_file());
}

#[test]
fn rejects_traversal_name() {
    Command::cargo_bin("truss-rs")
        .unwrap()
        .args(["new", "../escape"])
        .assert()
        .failure();
}
