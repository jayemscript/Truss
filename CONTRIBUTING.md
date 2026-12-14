# Contributing to Truss

Thanks for helping improve Truss. Contributions to the CLI, generated Axum starter, tests, and documentation are welcome.

## Before you start

- Read [AGENTS.md](AGENTS.md) for repository conventions and the [roadmap](docs/nestjs-inspired-rust-framework-roadmap.md) for milestone scope.
- Keep changes focused on the requested milestone. The current release line is v0.1.0, which covers the CLI and generated starter.
- For larger changes, open an issue or discussion first so the intended behavior can be agreed on.

## Development setup

Install Rust and Cargo. GNU Make is optional. From the repository root, run:

```bash
cargo fmt --all -- --check
cargo check --workspace --locked
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked
```

The equivalent Make targets are `make dev`, `make prod`, `make build`, and `make test`. Pass CLI arguments to the root `dev` or `prod` target with `ARGS`, for example `make dev ARGS="--version"`.

For CLI or template changes, also generate an app in a temporary directory, build it, and exercise the affected behavior. Keep temporary apps and build output outside tracked source files.

## Pull requests

- Describe the user-visible change and link the related issue when there is one.
- Include tests for behavior changes and update documentation when commands or generated files change.
- Keep formatting clean and ensure the CI checks pass on Windows and Linux.
- Do not commit `.pnpm-store`, build output, credentials, or unrelated generated files.
- Do not publish crates or create release tags without explicit maintainer direction.

## Commit and licensing

By submitting a contribution, you agree that it may be distributed under the repository's [Apache-2.0 license](LICENSE). Please retain existing copyright and license notices.
