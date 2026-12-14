# Changelog

Notable changes to Truss are recorded here. This project follows the roadmap's release versioning policy. Entries describe user-visible changes.

## [Unreleased]

### Added

- Contribution guidance and a security reporting policy.

## [0.1.0] - 2026-12-14

### Added

- `truss --help` and `truss --version` commands.
- `truss new <app>` to generate a self-contained Axum backend starter.
- `truss new <app> --run` to generate and start an application.
- A JSON `GET /health` endpoint with configurable `HOST` and `PORT` and graceful shutdown.
- Optional Make targets for development, production, build, and tests.
- Windows and Linux CI checks for formatting, compilation, Clippy, tests, release builds, and packaging.
