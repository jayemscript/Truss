# Truss

Truss is a NestJS-inspired Rust backend framework and CLI built on Axum, Tokio, and Tower. The v0.1.0 CLI generates self-contained Axum applications. Framework libraries and third-party extension APIs are planned for v0.2.0 onward.

## Requirements

- Rust and Cargo 1.85 or newer
- GNU Make is optional

## Install v0.1.0 from this checkout

```bash
cargo install --path . --locked
```

The Cargo package is `truss-rs-cli`, and its installed command is `truss`. v0.1.0 is available from this repository. It has not been published to crates.io. If another application already provides a `truss` executable on your `PATH`, use a separate Cargo install root to avoid replacing it.

To test the CLI from another checkout or computer, install from a clean clone, generate an application in a folder outside the checkout, and build it there. The generated project contains its own manifest and source files. It does not require a path back to this repository.

## Planned framework packages

Starting with v0.2.0, Truss will grow into a Cargo workspace with independently versioned packages. The CLI stays in the repository root. Framework packages will live under `crates/` and use the `truss-rs-*` naming family. The `truss-rs` package will expose the Rust library as `truss`, so applications can use the planned import `use truss::prelude::*`.

These examples describe planned package names and usage. They will work after publication:

```bash
cargo install truss-rs-cli
cargo add truss-rs
```

Official packages are not published yet. Package names must be checked again before release. Community extensions will use regular Cargo dependencies and public registration APIs. Dynamic plugin loading is not planned.

The planned workspace keeps the CLI at the root and adds the facade and adapters under `crates/` as they are implemented. A separate library crate will be able to implement a public module contract and register with an application. The first extension example is `MessagesModule` alongside an app's `HealthModule`.

See the [versioned roadmap](docs/nestjs-inspired-rust-framework-roadmap.md) for package responsibilities, release order, and v0.2.0 extension acceptance criteria.

## Generate and run

```bash
truss --help
truss --version
truss new my-app
cd my-app
cargo run
```

Or create the app and run it immediately with `truss new my-app --run`.
The generated app serves `GET /health` at `http://127.0.0.1:3000/health` and returns `{"status":"ok"}`. Set `HOST` and `PORT` to change the listener.

## Make commands

GNU Make is optional. From the Truss checkout:

```bash
make dev ARGS="--version"
make prod ARGS="new my-app"
make build
make test
```

Generated applications also include `make dev`, `make prod`, `make build`, and `make test`. Their Cargo equivalents are `cargo run`, `cargo run --release`, `cargo build --release`, and `cargo test`.

## Development checks

```bash
cargo fmt --all -- --check
cargo check --workspace --locked
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for contribution instructions, [SECURITY.md](SECURITY.md) to report a vulnerability, and [CHANGELOG.md](CHANGELOG.md) for release history.
