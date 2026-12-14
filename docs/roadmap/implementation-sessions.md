# Roadmap implementation sessions

This page tracks the documentation alignment and the first framework milestone. Keep each handoff current so the next session can continue from verified work.

## Session 1 — Roadmap and package policy

**Milestone and outcome** — Split the roadmap into an index and release-specific checklists. Establish the `truss-rs-*` package family and public facade contract.

**Scope** — `docs/nestjs-inspired-rust-framework-roadmap.md` and `docs/roadmap/releases/`. No Cargo workspace or runtime changes.

**Dependencies** — Package names and import choices were confirmed with the project owner. The current root CLI package remains `truss-rs-cli`, with executable `truss`.

**Acceptance** — The index names every release and introduced package. Each release file has its checklist and acceptance criteria. The v0.1.0 checklist separates implemented behavior, cross-platform verification, and publication.

**Handoff** — Complete. The overview and twelve release checklists are split into `docs/roadmap/releases/`. The package policy lives in the index.

## Session 2 — README and website alignment

**Milestone and outcome** — Explain source installation, planned package installation, Rust crate imports, and external extensions consistently.

**Scope** — `README.md`, website landing page, Concepts, Getting started, CLI reference, and Roadmap.

**Dependencies** — Session 1 index and release files.

**Acceptance** — Website roadmap reads release descriptions and checklists from the split files. Available and planned commands are clearly labeled. Website lint, types, and production build pass.

**Handoff** — Complete. README and Concepts, Getting Started, CLI, and Roadmap describe planned `truss-rs-*` packages. The parser reads the per-release files. Website lint, TypeScript, and production build pass.

## Session 3 — v0.1.0 independent workflow

**Milestone and outcome** — Verify a clean source install can generate an application outside the Truss checkout, build it, start it, and serve HTTP 200 from `/health`.

**Scope** — Existing CLI and embedded starter template. No registry publication.

**Dependencies** — Sessions 1 and 2 may proceed independently.

**Acceptance** — Run the flow on Windows and Linux. Also check `--run`, invalid names, nonempty destination protection, host and port configuration, graceful shutdown, and optional Make targets.

**Handoff** — Windows clean source install, out-of-checkout generation/build, configured port, and `/health` response were verified in a temporary folder. CLI tests and packaging passed. Linux end-to-end HTTP verification remains open, so the release checkbox stays incomplete.

## Session 4 — v0.2.0 public module API

**Milestone and outcome** — Add the first public framework crates and demonstrate an independently authored feature module.

**Scope** — Root CLI remains in place. Add `truss-rs`, `truss-rs-core`, and `truss-rs-axum` under `crates/`, a separate Messages feature crate, and a consumer example.

**Dependencies** — Session 1 defines the package names and `truss::prelude::*` import. Session 3 verifies the existing CLI workflow before generator changes.

**Acceptance** — An example mounts local `HealthModule` and external `MessagesModule`, serves both routes, accepts direct Axum routes and Tower layers, reports duplicate routes clearly, and builds outside the checkout. Keep core free of HTTP types.

**Handoff** — First slice implemented. The facade, HTTP-independent module graph, Axum adapter, controller builder, independent Messages crate, consumer app, direct Axum route, Tower layer, duplicate route validation, and request tests are present. Workspace and example tests pass. A temporary copy of the workspace, crates, and consumer builds successfully outside the checkout. Remaining v0.2.0 work includes the `generate module` CLI command. Do not mark v0.2.0 complete yet.
