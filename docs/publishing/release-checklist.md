# Truss release checklist

## Before publishing

- [ ] Confirm the package versions and changelog title and notes.
- [ ] Run the Rust workspace checks, example checks and website checks.
- [ ] Build and inspect every verified `.crate` archive.
- [ ] Confirm examples still declare `publish = false`.
- [ ] Review the generated modular and standalone applications.
- [ ] Confirm `crates-api-key.txt` exists, is ignored and is untracked. The release manager checks this without printing its contents.
- [ ] Confirm GitHub CLI and authenticated Git access are ready.
- [ ] Commit the reviewed release changes to `main` and ensure `main` matches `origin/main`.
- [ ] Confirm the package names and tag are available.

## Publish

Run the single explicit command. It has no confirmation or credential prompt.

```powershell
make cargo-crates-publish
```

The release manager publishes the core, Axum adapter, facade and CLI in that order. It validates registry checksums, verifies the installed CLI and generated apps, then creates the annotated version tag and GitHub Release.

## If the release stops

Inspect the error and the saved release progress, then resume after resolving any reported blocker.

```powershell
make cargo-crates-resume
```

Never yank a package or move a tag automatically as a recovery step. Resolve unexpected registry, tag or GitHub state manually and verify it before resuming.

## After publication

- [ ] Confirm all four crate pages and installation instructions.
- [ ] Confirm the version tag and GitHub Release point to the release commit.
- [ ] Review the post-publication website status update before publishing documentation changes.
