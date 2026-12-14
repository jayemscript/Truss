use assert_cmd::Command;
use predicates::prelude::*;

#[test]
fn generates_registers_and_protects_feature_modules() {
    let temp = tempfile::tempdir().unwrap();
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(temp.path())
        .args(["new", "my-api"])
        .assert()
        .success();
    let app = temp.path().join("my-api");

    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(&app)
        .args(["generate", "module", "messages"])
        .assert()
        .success();
    for file in ["mod.rs", "controller.rs", "service.rs"] {
        assert!(app.join("src/modules/messages").join(file).is_file());
    }
    let generated = std::fs::read_to_string(app.join("src/modules/mod.rs")).unwrap();
    assert!(generated.contains("pub mod messages;"));
    assert!(
        generated
            .contains("builder = builder.module(messages::MessagesModule::new(messages_service));")
    );

    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(&app)
        .args(["g", "module", "messages"])
        .assert()
        .failure()
        .stderr(predicate::str::contains("already exists"));

    let mut edited = generated;
    edited.push_str("\n// user code preserved\n");
    std::fs::write(app.join("src/modules/mod.rs"), &edited).unwrap();
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(&app)
        .args(["generate", "module", "users"])
        .assert()
        .success();
    let updated = std::fs::read_to_string(app.join("src/modules/mod.rs")).unwrap();
    assert!(updated.ends_with("// user code preserved\n"));
    assert!(updated.contains("pub mod users;"));
}

#[test]
fn rejects_invalid_names_before_writing() {
    let temp = tempfile::tempdir().unwrap();
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(temp.path())
        .args(["new", "my-api"])
        .assert()
        .success();
    let app = temp.path().join("my-api");
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(&app)
        .args(["generate", "module", "../escape"])
        .assert()
        .failure();
    assert!(!temp.path().join("escape").exists());
}

#[test]
fn explains_unsupported_project_layouts() {
    let temp = tempfile::tempdir().unwrap();
    Command::cargo_bin("truss-rs")
        .unwrap()
        .current_dir(temp.path())
        .args(["generate", "module", "messages"])
        .assert()
        .failure()
        .stderr(predicate::str::contains(
            "requires a Truss modular application",
        ));
}
