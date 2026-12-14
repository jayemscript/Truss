# Changelog

Notable Truss changes are recorded here. Entries describe user-visible behavior and follow the release versioning policy in the roadmap.

## [Unreleased]

### Added

- Additional framework work, package verification, documentation, and release automation.

## [0.2.0] - Unreleased

### Added

- The `truss-rs-core`, `truss-rs-axum`, and `truss-rs` framework packages at version `0.2.0`.
- Typed module service export declarations and validation for imports, exports, duplicate modules, and import cycles.
- An Axum application builder that composes framework modules with direct Axum routers and Tower layers.
- Controller route declarations with prefixes and method-specific route builders.
- A modular application template as the default for `truss-rs new` and the standalone Axum template through `--standalone`.
- `truss-rs generate module <name>` and the `truss-rs g module <name>` alias.
- A separate Messages feature crate and modular consumer example using constructor-based service wiring.
- Windows PowerShell release preparation, archive verification, automatic publishing, and recovery commands.
- The `truss-rs-cli` package provides the `truss-rs` executable.
- The v0.2.0 packages have not been published; live publication remains a separate release action.

**Planned release title** Truss v0.2.0 — Modular Framework Foundation.

## [0.1.0] - 2026-12-14

### Added

- `truss --help` and `truss --version` commands.
- `truss new <app>` to generate a self-contained Axum backend starter.
- `truss new <app> --run` to generate and start an application.
- A JSON `GET /health` endpoint with configurable `HOST` and `PORT` and graceful shutdown.
- Optional Make targets for development, production, build, and tests.
- Windows and Linux CI checks for formatting, compilation, Clippy, tests, release builds, and packaging.
