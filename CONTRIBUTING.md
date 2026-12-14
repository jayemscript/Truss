# Contributing to Truss

Contributions to the CLI, framework crates, generated applications, examples, tests, website, and documentation are welcome.

## Before you start

- Read [AGENTS.md](AGENTS.md) for repository conventions and the [roadmap](docs/nestjs-inspired-rust-framework-roadmap.md) for milestone scope.
- The current implementation is preparing the v0.2.0 framework release. The official crates remain unpublished.
- Keep core module contracts independent of Axum and HTTP types. Use Axum for routing, Tower for middleware, Tokio for async work, explicit registration, and constructor-passed dependencies.
- Preserve the direct Axum integration path and generated project compatibility.

## Development setup

Install Rust and Cargo. GNU Make is optional. From the repository root, run:

```bash
cargo fmt --all -- --check
cargo check --workspace --locked
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked
cargo test --workspace --doc --locked
cargo check -p truss-rs --no-default-features --locked
cargo test --manifest-path examples/modular-app/Cargo.toml --locked
```

The `messages-feature` and `modular-app` example packages are excluded from the workspace, so check them separately. The root `make test` target runs workspace tests.

For CLI or template changes, generate both modular and standalone apps outside the checkout. Build and start them, exercise the health and generated feature endpoints, and check behavior that your change affects. Use temporary paths outside tracked source files.

## Package authoring

- Use workspace package metadata and shared dependency versions for official packages.
- Keep each publishable package's README, license, description, documentation URL, and archive inclusion rules accurate.
- Keep examples and test fixtures out of publishable archives.
- Verify extracted package archives and build consumers outside the repository before calling a package release-ready.
- Keep registry install instructions marked as pending until the crates are actually available.

## Documentation and website

Update the repository docs and the relevant website routes when public APIs, commands, generated files, or release status change. Read `website/AGENTS.md` and the installed Next.js documentation before editing the website. Use a pnpm store outside the repository and do not commit generated build output.

## Pull requests

- Describe the user-visible change and link the related issue when there is one.
- Include tests for behavior changes and update documentation when commands or generated files change.
- Keep formatting clean and ensure the CI checks pass on Windows and Linux.
- Do not commit `.pnpm-store`, build output, credentials, or unrelated generated files.
- Do not publish crates or create release tags without explicit maintainer direction.

## Release preparation

See the [publishing guide](docs/publishing/README.md). Release preparation is local and reviewable. The automated publisher must not run from CI. Live publication requires an explicit release request and a clean release commit on `main`.

## Commit and licensing

By submitting a contribution, you agree that it may be distributed under the repository's [Apache-2.0 license](LICENSE). Please retain existing copyright and license notices.
