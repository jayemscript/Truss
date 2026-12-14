# Truss

Truss generates runnable Rust backend applications built with Axum.

## Requirements

- Rust and Cargo 1.85 or newer
- GNU Make is optional

## Install from this checkout

```bash
cargo install --path . --locked
```

The installed command is `truss`. If another application already provides a `truss` executable on your `PATH`, use a separate Cargo install root to avoid replacing it.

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
