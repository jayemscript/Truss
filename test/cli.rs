use assert_cmd::Command;
use predicates::prelude::*;

#[test]
fn displays_help_and_version() {
    Command::cargo_bin("truss")
        .unwrap()
        .arg("--help")
        .assert()
        .success()
        .stdout(predicate::str::contains("Generate a Rust backend"));
    Command::cargo_bin("truss")
        .unwrap()
        .arg("--version")
        .assert()
        .success()
        .stdout(predicate::str::contains("0.1.0"));
}

#[test]
fn generates_project_and_preserves_nonempty_destination() {
    let temp = tempfile::tempdir().unwrap();
    Command::cargo_bin("truss")
        .unwrap()
        .current_dir(temp.path())
        .args(["new", "hello-api"])
        .assert()
        .success();
    assert!(temp.path().join("hello-api/src/main.rs").is_file());
    Command::cargo_bin("truss")
        .unwrap()
        .current_dir(temp.path())
        .args(["new", "hello-api"])
        .assert()
        .failure();
    assert!(temp.path().join("hello-api/src/main.rs").is_file());
}

#[test]
fn rejects_traversal_name() {
    Command::cargo_bin("truss")
        .unwrap()
        .args(["new", "../escape"])
        .assert()
        .failure();
}
