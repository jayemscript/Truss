# Truss

Truss is a modular Rust backend framework and CLI built on Axum, Tokio, and Tower. The workspace contains a CLI, an HTTP independent module graph, an Axum adapter, and a public framework facade.

## Release status

The four official packages are being prepared at version `0.2.0`. They are not published to crates.io yet. The CLI can be installed from this checkout. Registry install commands are included as a preview and will work after publication.

| Package | Version | Purpose | Availability |
| --- | --- | --- | --- |
| `truss-rs-cli` | `0.2.0` | Application and module generation | Source install available |
| `truss-rs-core` | `0.2.0` | Module contracts and validation | Pending publication |
| `truss-rs-axum` | `0.2.0` | Axum controllers and application composition | Pending publication |
| `truss-rs` | `0.2.0` | Public framework facade | Pending publication |

## Requirements

- Rust and Cargo 1.85 or newer
- GNU Make is optional

## Install the CLI from this checkout

```bash
cargo install --path . --locked
```

The package is `truss-rs-cli`, and the executable is `truss`. The first public crates.io release is planned for v0.2.0. Package names and availability will be checked again before publishing. If another application already provides a `truss` executable on your `PATH`, use a separate Cargo install root to avoid replacing it.

## Create an application

The default starter uses Truss modules and the `truss-rs` framework package.

```bash
truss new my-api
cd my-api
cargo run
```

The modular starter serves `GET /health` as `{"status":"ok"}`. Set `HOST` and `PORT` to change the listener. It shuts down gracefully on Ctrl+C.

Until the framework packages are published, the generated modular app needs packaged local dependencies for a pre-release build. See the [publishing guide](https://github.com/jayemscript/Truss/blob/main/docs/publishing/README.md) for the package verification workflow.

To generate and start immediately, run `truss new my-api --run` after the framework packages are available.

## Keep the standalone Axum starter

The original self-contained Axum application remains available.

```bash
truss new my-api --standalone
cd my-api
cargo run
```

This starter has no dependency on Truss workspace crates and serves `GET /health`.

## Generate a feature module

From a generated modular application, install the matching CLI and run:

```bash
truss generate module messages
```

The command creates a module, controller and service under `src/modules/messages/`, adds the module to the generated registration sections, and serves `GET /messages`. The short alias is `truss g module messages`.

Modules declare their imports and typed service exports. Applications pass service values through explicit Rust constructors. The framework does not resolve providers automatically in v0.2.0.

## Use Truss from an existing application

After publication, the facade will be installed with:

```bash
cargo add truss-rs
```

```rust
use truss::prelude::*;
```

For now, the workspace and the external consumer example demonstrate these APIs locally. See [examples/modular-app](examples/modular-app) and [examples/messages-feature](examples/messages-feature).

## Development

```bash
cargo fmt --all -- --check
cargo check --workspace --locked
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked
cargo test --manifest-path examples/modular-app/Cargo.toml --locked
```

GNU Make is optional. From the repository root, run `make dev ARGS="--version"`, `make build`, or `make test`.

See [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md), the [versioned roadmap](docs/nestjs-inspired-rust-framework-roadmap.md), and [CHANGELOG.md](CHANGELOG.md).
