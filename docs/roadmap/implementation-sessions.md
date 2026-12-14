# Roadmap implementation sessions

This page tracks implementation of the v0.2.0 framework and release preparation. Record verified outcomes and keep live publication as a separate action.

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

## Session 5 — Workspace package metadata

**Milestone and outcome** — Align the four official package versions and publication metadata for v0.2.0.

**Scope** — Root and framework Cargo manifests, package READMEs and license files. Shared lockfile remains owned by the lead session.

**Dependencies** — Existing v0.2 workspace packages and the approved release package list.

**Acceptance** — All four manifests resolve to v0.2.0, inherit shared metadata where possible, include package documentation and license files, and keep examples unpublished.

**Handoff** — Complete. All four official packages inherit version `0.2.0`, edition 2024, Apache-2.0, repository, and Rust 1.85. Package READMEs, licenses, docs links, and explicit archive lists are present. `cargo metadata` and all four archive inspections passed.

## Session 6 — Core module contracts

**Milestone and outcome** — Declare typed service exports and validate module imports without adding runtime dependency injection.

**Scope** — `truss-rs-core` API and tests.

**Dependencies** — Session 5 package metadata.

**Acceptance** — Validate typed exports, missing modules and exports, duplicate modules and exports, and import cycles. Keep the crate free of HTTP dependencies.

**Handoff** — Complete. `ModuleMetadata::export::<T>()` and `import_export::<T>()` declare typed service contracts. `ModuleGraph` reports duplicate and missing typed exports alongside existing import and cycle errors. Core tests and Rustdoc tests passed.

## Session 7 — Axum controller declarations

**Milestone and outcome** — Derive route metadata and Axum composition from shared controller declarations.

**Scope** — `truss-rs-axum` route and application builder APIs.

**Dependencies** — Session 6 module graph contract.

**Acceptance** — Validate method/path conflicts before router construction, support prefixes and standard methods, compose direct Axum routers, and report composition failures.

**Handoff** — Complete on the current Windows runner. Controllers now declare GET, POST, PUT, PATCH, DELETE, HEAD, and OPTIONS routes. Application building validates modules and declared routes before composing routers. Tests passed for prefixes, multiple methods on one path, duplicate routes, direct Axum routes, and opaque-router conflicts. Linux CI remains required.

## Session 8 — Facade and reference consumer

**Milestone and outcome** — Expose supported APIs through `truss::prelude::*` and demonstrate constructor-based module wiring.

**Scope** — `truss-rs` facade and excluded example packages.

**Dependencies** — Sessions 6 and 7.

**Acceptance** — Public imports and docs compile, default and no-default feature configurations work, and a local and external module serve endpoints through one application builder.

**Handoff** — Complete on the current Windows runner. The facade exports the service contract type and HTTP API. The independent Messages module and application pass a shared service through constructors. Workspace doctests, `--no-default-features`, and the separate example test/build passed. Linux CI remains required.

## Session 9 — Modular and standalone CLI starters

**Milestone and outcome** — Generate modular applications by default while retaining the standalone Axum starter.

**Scope** — CLI parser, reusable command handlers, validation, and embedded templates.

**Dependencies** — Session 8 public API and package version.

**Acceptance** — Test help/version, modular and standalone file layouts, app version `0.1.0`, protected destinations, and `--run` behavior.

**Handoff** — Complete on Windows. The v0.2.0 CLI has reusable command handlers, validation, and embedded modular and standalone starters. The packaged CLI installed into an isolated root, generated both starter modes, honored `--run`, served `/health`, and shut down gracefully. The modular app and generated feature served `/health` and `/messages` with HTTP 200. Rust 1.85 generated-app checks passed. Linux CI remains pending.

## Session 10 — Feature module generator

**Milestone and outcome** — Create module, controller, and service files and add them to generated registration sections.

**Scope** — CLI module generation and its integration tests.

**Dependencies** — Session 9 modular application structure.

**Acceptance** — Cover name normalization, invalid and duplicate names, marked-section updates, preservation of user code, rollback, compilation, and HTTP behavior.

**Handoff** — Complete on Windows. The generator writes service, controller, and module files, registers them between markers, preserves surrounding user code, and rejects invalid, duplicate, unsupported, or malformed projects. Tests cover recovery after an interrupted registration write. The packaged CLI generated the module and served `/messages` with HTTP 200. Linux CI remains pending.

## Session 11 — Package and consumer verification

**Milestone and outcome** — Inspect all official v0.2.0 archives and verify an installed CLI against extracted package sources.

**Scope** — Cargo packaging, archive inspection, and generated consumers. No registry publication.

**Dependencies** — Sessions 5–10.

**Acceptance** — Inspect all four archives, install the CLI package in isolation, compile generated consumers from extracted framework archives, and verify both app modes on Rust 1.85.

**Handoff** — Complete on Windows. `scripts/release.ps1 -Action Package` passed. It created and inspected all four archives, checked required README/license/source/template files and excluded credentials and website artifacts, installed the archived CLI, built and served generated modular/standalone apps, and repeated the consumer checks on Rust 1.85. The independent Messages consumer had already passed separate example tests/builds. Linux CI remains pending.

## Session 12 — Authentication and release preflight

**Milestone and outcome** — Load the local crates.io token automatically and reject unsafe release state before upload.

**Scope** — PowerShell credential handling, metadata validation, and branch/tag preflight.

**Dependencies** — Session 5; independent of framework implementation.

**Acceptance** — Synthetic-token tests cover whitespace, malformed/multiline input, missing files, ignored/untracked checks, environment redaction, and noninteractive failures. Live publishing requires clean `main` equal to `origin/main`, matching packages, and no conflicting local or remote tag or GitHub Release.

**Handoff** — Complete through mocked tests. Publish and resume read only the ignored repository-root file, never fall back to Cargo credentials, and pass the token through the Cargo token provider environment. Missing/invalid credentials fail without prompting. Mocked preflight tests cover branch, clean tree, remote commit, local/remote tags, and GitHub Release. The real key was not read and no Git command was run after the user's prohibition.

## Session 13 — Publishing, recovery, and Make targets

**Milestone and outcome** — Implement noninteractive publish/resume commands with registry reconciliation and release state.

**Scope** — PowerShell release manager, Make entry points, and mocked external operations.

**Dependencies** — Sessions 11–12.

**Acceptance** — Verify dependency order, checksum checks, uncertain upload recovery, resume state, token redaction, and dry-run zero mutations with synthetic or mocked operations.

**Handoff** — Implemented and mocked. The sequence is core, Axum adapter, facade, then CLI. State contains commit, archive checksums, and completed steps, never credentials. Registry timeouts are reconciled before retry; interrupted releases resume after checksum-verifying completed uploads. Tags are annotated and never overwritten. `pwsh -NoProfile -NonInteractive -File ./scripts/tests/run-all.ps1` passed. No live publish, tag, push, or Git command was run after the user's prohibition.

## Session 14 — Repository and publishing documentation

**Milestone and outcome** — Align repository guidance with the implemented packages, generated apps, release commands, and credential model.

**Scope** — README, changelog, contributing/security policy, roadmap, and publishing guide.

**Dependencies** — Sessions 8–13.

**Acceptance** — Document current behavior, Windows setup, package availability, Rust MSRV, recovery, and separate release authorization.

**Handoff** — Complete. Repository docs identify v0.1.0 as source history, keep registry availability pending, document the verified Rust 1.85 minimum, and describe automatic noninteractive publishing and recovery. Live release prerequisites remain documented.

## Session 15 — Website documentation

**Milestone and outcome** — Document v0.2.0 APIs, CLI, generated apps, modules, packages, roadmap, examples, and releases on the website.

**Scope** — Website routes and server-only release metadata.

**Dependencies** — Sessions 8–14.

**Acceptance** — Preserve existing design and themes; pass lint, route type generation, TypeScript, and production build.

**Handoff** — Complete on the Windows runner. Website checks passed using the pinned pnpm version and a store outside the repository. Package availability remains Pending publication. Linux CI remains pending.

## Session 16 — CI integration and release rehearsal

**Milestone and outcome** — Run framework, package, generated-app, MSRV, release-mock, and website checks in Windows/Linux CI.

**Scope** — GitHub Actions verification workflow and release rehearsal evidence. No publishing credentials.

**Dependencies** — Sessions 11–15.

**Acceptance** — CI covers Windows and Linux, Rust 1.85 consumers, inspected archives, mocked PowerShell checks, and website build. Rehearse dry-run and recovery without remote mutations.

**Handoff** — CI configuration covers Windows/Linux Rust and generated-app checks, archive verification, synthetic release tests, Rust 1.85, and website validation. The full Windows dry run passed, including read-only crate availability checks; it created no external release artifacts. Local Linux CI remains pending. The workflow contains no publishing credentials and no publish action.

## Session 17 — Live release

**Milestone and outcome** — Publish four crates, verify consumers, push an annotated tag, and create the GitHub Release.

**Scope** — External crates.io, Git, and GitHub mutations.

**Dependencies** — Sessions 11–16 and a separate explicit release request.

**Acceptance** — Run only from a clean `main` commit equal to `origin/main`, after all CI and registry checks pass.

**Handoff** — Not started. The user prohibited Git commands in this implementation session. No crates, tags, pushes, or GitHub Releases were created.

## Prepublication follow-up — CLI command and archive recovery

**Milestone and outcome** — Give the CLI a distinct installed command and make release checksums match the archives uploaded to crates.io.

**Scope** — Rename the `truss-rs-cli` executable to `truss-rs`; update user-facing references; package each live crate from the clean release checkout immediately before publishing; record and recheck per-package archive checksums; migrate only an empty legacy release checkpoint.

**Dependencies** — Sessions 5–16 and the stopped v0.2.0 release attempt.

**Acceptance** — The `truss-rs` command passes generated-app checks. Mocked release tests cover package order, checksum mismatches, checkpoint migration, interruption, and resume. All four registry versions remain absent before a fresh attempt.

**Handoff** — The v0.2.0 CLI command is `truss-rs`; package name and facade Rust library name remain unchanged. All four v0.2.0 package versions remain available on crates.io. The prior empty schema 1 checkpoint is preserved and will be archived only after a fresh release passes branch, tag, GitHub Release, verification, and registry preflights. `make cargo-crates-test`, workspace tests, formatting, Clippy, and the full Windows release dry run passed. The dry run verified package archives, generated apps on the current toolchain and Rust 1.85, the website production build, and registry availability without external mutations. Website lint, route type generation, and TypeScript checks passed. Linux CI remains pending. No Git command, live crate upload, tag, push, or GitHub Release was performed.
