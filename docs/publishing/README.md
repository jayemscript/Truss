# Publishing Truss

This guide starts with local testing, then explains how to prepare and publish a release. Run the commands from the repository root in PowerShell 7. The Makefile finds the PowerShell executable for you.

## How many packages are there?

Truss has **four official packages**. They share one release version and publish in dependency order.

| Order | Package | What it contains |
| --- | --- | --- |
| 1 | `truss-rs-core` | HTTP-independent module contracts and validation |
| 2 | `truss-rs-axum` | Axum controllers and application composition; depends on core |
| 3 | `truss-rs` | The public framework facade; depends on core and Axum |
| 4 | `truss-rs-cli` | The `truss-rs` command and embedded application templates |

`examples/messages-feature` and `examples/modular-app` are examples, not release packages. Both use `publish = false`.

## What you need

- Rust and Cargo 1.85 or newer
- GNU Make and PowerShell 7
- The website's pinned pnpm version and installed website dependencies for the full dry run
- Authenticated Git access and GitHub CLI only when publishing live
- The ignored `crates-api-key.txt` file only when publishing live

The current first public release is v0.2.0. Its version is already set in the workspace; do not run the version command when preparing that release.

If website dependencies are not installed, install them once with the pnpm store outside the repository:

```powershell
Push-Location .\website
pnpm install --frozen-lockfile --store-dir "$env:TEMP\pnpm-store"
Pop-Location
```

## Start here: test your changes

From the repository root, run these one at a time:

```powershell
make cargo-crates-test
make cargo-crates-dry-run
```

The first command tests the mocked release and credential checks. The dry run checks the Rust workspace, Rust 1.85 compatibility, package archives, generated applications, website, and crate availability on crates.io. It does not read the API key or publish anything. It needs network access for registry checks.

Rust 1.85 must be installed for the full dry run. Install it once if needed:

```powershell
rustup toolchain install 1.85.0
```

If you only changed the website, use the shorter check:

```powershell
make docs-check
```

## Prepare a release

### 1. Finish the code change

Change the crate or crates you intend to update. For a release after v0.2.0, prepare a new coordinated version. For example:

```powershell
make cargo-crates-version VERSION=0.2.1
```

This updates the official package versions, internal dependency requirements, templates, and lockfiles. It also adds a draft section to `CHANGELOG.md`. Review those changes and replace the draft title and notes before continuing.

### 2. Test the release candidate

```powershell
make cargo-crates-test
make cargo-crates-dry-run
```

The dry run is safe on a feature branch and with uncommitted changes. It does not publish, create tags, or create a GitHub Release.

### 3. Open and merge the PR

Commit and push the reviewed changes on your feature branch, then open a PR targeting `main`. Wait for the Windows and Linux CI checks to pass before merging.

### 4. Check the merged release

After the PR is merged, update your local `main` to the merged commit and make sure the working tree is clean. Then run:

```powershell
make cargo-crates-check
make cargo-crates-dry-run
```

The release manager requires the live release commit to be on `main` and exactly match `origin/main`. The credential check verifies that `crates-api-key.txt` is ignored and untracked without displaying or reading its contents.

## Publish all four packages

Publishing is a separate live action. Run this only when you are ready to upload crates and create the release tag and GitHub Release:

```powershell
make cargo-crates-publish
```

The command automatically loads the one-line crates.io token from the ignored `crates-api-key.txt` file. It does not prompt or use a saved Cargo token as a fallback. It verifies the release, then publishes all four packages in the order shown above, checks each registry checksum, verifies the published `truss-rs` CLI, pushes an annotated tag, and creates a GitHub Release.

No `cargo login` is needed. GitHub CLI authentication is separate. Install and authenticate it once if needed:

```powershell
winget install --id GitHub.cli
gh auth login
```

After a successful release, the manager saves a website status proposal under local application data. Review it and apply the update to `website/publication-status.json` separately.

If a release is interrupted after publishing begins, resume it with:

```powershell
make cargo-crates-resume
```

Resume rechecks the registry and saved checksums before skipping completed uploads. It stops if remote state conflicts with the saved release.

## Updating only one crate

You may change code in just one crate, but Truss releases all four official packages with the same version. The supported release command still publishes the coordinated set in dependency order, so use the steps above after changing one crate.

The installed `truss-rs-cli` package provides the `truss-rs` executable. Cargo also has a command to publish one package, for example:

```powershell
cargo publish --package truss-rs-core --registry crates-io --locked
```

That raw Cargo command does **not** load the token from `crates-api-key.txt` and does not run Truss's branch, archive, recovery, or GitHub release checks. The current release tooling has no supported single-package publish command. Use the coordinated `make cargo-crates-publish` workflow for official releases.

## Useful commands

| Command | Purpose |
| --- | --- |
| `make cargo-crates-info` | Show package names, versions, and publish order |
| `make cargo-crates-check` | Check release metadata and credential-file privacy |
| `make cargo-crates-package` | Build and inspect archives and the packaged CLI |
| `make cargo-crates-test` | Run mocked release automation tests |
| `make cargo-crates-dry-run` | Run the full non-publishing release rehearsal |
| `make cargo-crates-version VERSION=0.2.1` | Prepare the next coordinated version |
| `make cargo-crates-publish` | Publish all four packages and create the GitHub Release |
| `make cargo-crates-resume` | Resume an interrupted live release |
| `make docs-check` | Lint, type-check, and build the website |

The website check uses installed dependencies and does not create `.pnpm-store` in the repository. Keep any pnpm install store outside the checkout.
