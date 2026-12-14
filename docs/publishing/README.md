# Publishing Truss packages

The release manager prepares and verifies releases locally. It publishes only when you run the explicit `cargo-crates-publish` command. CI does not publish crates or create releases.

## Requirements

- Rust and Cargo
- PowerShell 7
- GNU Make for the short commands
- Git with authenticated access to `origin`
- GitHub CLI with an authenticated account that can create releases
- A crates.io API token in the ignored `crates-api-key.txt` file at the repository root

Install GitHub CLI on Windows and authenticate once.

```powershell
winget install --id GitHub.cli
gh auth login
```

The API token file must contain one token on one line. Release and resume load it automatically. They never prompt for credentials or use a saved Cargo token as a fallback. The file must remain untracked and ignored. Do not add it to a commit, release archive, build log or shared environment file.

The token is passed to the Cargo publishing process through `CARGO_REGISTRY_TOKEN` and is removed from that process environment when Cargo exits. The release state and GitHub release notes contain no credentials.

## Inspect and prepare

```powershell
make cargo-crates-info
make cargo-crates-check
make cargo-crates-package
make cargo-crates-dry-run
```

The version command updates coordinated package versions and lockfiles, then adds a draft changelog section for review.

```powershell
make cargo-crates-version VERSION=0.2.1
```

Review and commit the resulting changes before any live release. The release title and notes come from the versioned `CHANGELOG.md` section.

Package and dry-run checks copy the source into a temporary directory outside the checkout. The copy excludes Git metadata, credentials, `.env` files, build output and package-manager caches. Cargo performs normal archive verification from this snapshot. The temporary source and extracted archives are removed after inspection.

## Publish and resume

Live publishing requires a clean `main` checkout whose commit exactly matches `origin/main`. The manager verifies package archives, workspace checks, examples, website checks, crate availability, access to existing crate ownership and GitHub state before publishing anything.

```powershell
make cargo-crates-publish
```

There are no confirmation prompts. The manager publishes `truss-rs-core`, `truss-rs-axum`, `truss-rs` and `truss-rs-cli` in dependency order. It waits for each exact version to appear in the crates.io index and compares its checksum with the reviewed archive. It then installs and exercises the published CLI, creates and pushes an annotated tag, and creates a GitHub Release.

If a release stops after publication begins, use:

```powershell
make cargo-crates-resume
```

Progress is stored under the user's local application data directory. It is keyed by repository and release version and records the commit, package archive checksums and completed operations. Resume verifies the registry state before skipping a published package. It will stop when remote state conflicts with the saved release.

After successful publication, the manager writes a `publication-status-update-<version>.json` proposal alongside local release state. Review it before applying the update to `website/publication-status.json`. The release manager never edits or commits the website status file.

PowerShell can also run each action directly.

```powershell
pwsh -NoProfile -NonInteractive -File ./scripts/release.ps1 -Action Publish
pwsh -NoProfile -NonInteractive -File ./scripts/release.ps1 -Action Resume
```

## Package availability

Registry installation examples remain marked as pending until the packages are confirmed on crates.io. The release manager rechecks availability immediately before publishing.

## Local verification

The website check uses the pinned pnpm version and stores its package cache under the local Truss application data directory. It does not create `.pnpm-store` in the repository.

```powershell
make docs-check
pwsh -NoProfile -NonInteractive -File ./scripts/tests/authentication.tests.ps1
pwsh -NoProfile -NonInteractive -File ./scripts/tests/run-all.ps1
```

Use synthetic credentials in release automation tests. Never use the real key for test cases.
