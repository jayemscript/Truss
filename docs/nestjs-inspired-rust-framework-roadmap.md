# Truss Framework Roadmap

Truss is a NestJS-inspired Rust backend framework and CLI built on Axum, Tokio, and Tower. The v0.1.0 CLI is preserved as source history. The v0.2.0 source workspace adds the framework facade, module contracts, Axum adapter, and modular application generator. Crates.io publication remains pending.

This file is the roadmap index. Each release has a separate document with its deliverables, checklist, and acceptance criteria. The documentation website reads this index and those release files to display the roadmap.

## Release overview

| Version | What you ship | What a developer can do | Packages introduced |
| --- | --- | --- | --- |
| `v0.1.0` | CLI and starter project | Generate and run an Axum backend | `truss-rs-cli` |
| `v0.2.0` | Framework facade, core, HTTP adapter, feature modules, and external module example | Organize a backend into modules and mount controllers from an independent crate | `truss-rs`, `truss-rs-core`, `truss-rs-axum` |
| `v0.3.0` | Dependency injection container | Resolve providers across modules and replace them in tests | Extend `truss-rs-core` |
| `v0.4.0` | Controller and module attributes | Declare routes, modules, and injectable services with Rust attributes | `truss-rs-macros` |
| `v0.5.0` | HTTP request lifecycle | Apply guards, pipes, interceptors, and error filters | Extend core and Axum adapter |
| `v0.6.0` | Configuration, testing, and OpenAPI | Ship and test a documented API with production defaults | `truss-rs-config`, `truss-rs-testing`, `truss-rs-openapi` |
| `v0.7.0` | Advanced modules and provider lifetimes | Configure reusable modules and use request-scoped providers | Extend `truss-rs-core` |
| `v0.8.0` | WebSocket gateways and application events | Use shared services from HTTP and WebSocket handlers | `truss-rs-websocket` |
| `v0.9.0` | Microservice transport and headless runtime | Run standalone workers and consume broker messages | `truss-rs-microservices` |
| `v1.0.0-rc.1` | Compatibility and release candidate | Migrate a generated app and verify it against the candidate | All official packages |
| `v1.0.0` | Stable framework and CLI | Build HTTP, gateway, worker, and hybrid apps on documented APIs | Stable official packages |
| `v1.x` | Optional integrations and more adapters | Add features through crates that fit the application | Optional `truss-rs-*` packages |

## Package architecture

Keep the existing `truss-rs-cli` package at the repository root. Its executable remains `truss`, and `cargo install --path . --locked` remains the source-install workflow. Add framework workspace members under `crates/` when their roadmap milestone begins.

The public application package is `truss-rs`, with the Rust library target named `truss`, so applications can use `use truss::prelude::*;`. It re-exports common APIs and enables Axum support by default. Applications and extensions can use `truss-rs-core` for framework-neutral types and `truss-rs-axum` for HTTP integration. Core remains independent of HTTP. These v0.2.0 packages are implemented in the repository and await publication.

Community extensions are ordinary Rust packages. They depend on documented public APIs and register explicitly. Names such as `acme-truss-mailer` are examples only and belong to their authors. Dynamic plugin loading is outside this roadmap.

### Planned official packages

| Package | Role | First milestone |
| --- | --- | --- |
| `truss-rs-cli` | Generator and command line interface | v0.1.0 |
| `truss-rs` | Application facade, library target `truss` | v0.2.0 |
| `truss-rs-core` | HTTP-independent application and module contracts | v0.2.0 |
| `truss-rs-axum` | Axum router adapter | v0.2.0 |
| `truss-rs-macros` | Optional procedural macros | v0.4.0 |
| `truss-rs-config` | Typed configuration | v0.6.0 |
| `truss-rs-testing` | Application test tools | v0.6.0 |
| `truss-rs-openapi` | OpenAPI integration | v0.6.0 |
| `truss-rs-websocket` | WebSocket adapter | v0.8.0 |
| `truss-rs-microservices` | Message transport and headless runtime | v0.9.0 |

Registry names can change. Recheck availability before publication. The four v0.2.0 packages are source-available and have not yet been confirmed published. `truss` and `truss-cli` are already used by other crates, so these are avoided.

## Dependency direction

```mermaid
flowchart TD
    A[Application] --> B[truss-rs facade]
    B --> C[truss-rs-core]
    B --> D[truss-rs-axum]
    D --> C
    D --> E[Axum and Tower]
    A --> F[Community extension]
    F --> C
    F -. optional HTTP integration .-> D
    G[truss-rs-cli] --> H[Generated application]
    H --> B
```

## Versioning and publication

Keep tightly coupled official packages on the same milestone version through v1.0. Use Cargo workspace dependencies, a shared lockfile, and versioned path dependencies during workspace development. Publish dependencies before packages that consume them. Generated applications must build without repository-relative paths. Keep registry installation examples marked pending until each package is confirmed available.

Registry installation examples stay labeled planned until publication. Recheck package availability before release. Crate publication and release tags require a separate, explicit release request.

## Milestones

- [v0.1.0 — CLI and one-command starter](roadmap/releases/v0.1.0.md)
- [v0.2.0 — App bootstrap, modules, and external extensions](roadmap/releases/v0.2.0.md)
- [v0.3.0 — Dependency injection container](roadmap/releases/v0.3.0.md)
- [v0.4.0 — Rust attributes for modules and controllers](roadmap/releases/v0.4.0.md)
- [v0.5.0 — HTTP request lifecycle](roadmap/releases/v0.5.0.md)
- [v0.6.0 — Configuration, OpenAPI, and testing tools](roadmap/releases/v0.6.0.md)
- [v0.7.0 — Advanced modules and provider lifetimes](roadmap/releases/v0.7.0.md)
- [v0.8.0 — WebSocket gateways and application events](roadmap/releases/v0.8.0.md)
- [v0.9.0 — Microservice transport and headless runtime](roadmap/releases/v0.9.0.md)
- [v1.0.0-rc.1 — Compatibility and release candidate](roadmap/releases/v1.0.0-rc.1.md)
- [v1.0.0 — Stable framework](roadmap/releases/v1.0.0.md)
- [v1.x — Optional ecosystem](roadmap/releases/v1.x.md)

## Design references

- [Nidus workspace structure](https://github.com/vicotrbb/nidus/blob/main/Cargo.toml)
- [Nidus facade crate](https://github.com/vicotrbb/nidus/blob/main/crates/nidus/Cargo.toml)
- [Cargo workspaces](https://doc.rust-lang.org/cargo/reference/workspaces.html)
- [Cargo targets](https://doc.rust-lang.org/cargo/reference/cargo-targets.html)
- [Cargo dependencies](https://doc.rust-lang.org/cargo/reference/specifying-dependencies.html)
- [Axum router composition](https://docs.rs/axum/latest/axum/routing/struct.Router.html)
