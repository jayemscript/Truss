.PHONY: dev prod build test cargo-crates-info cargo-crates-check cargo-crates-package cargo-crates-dry-run cargo-crates-publish cargo-crates-resume cargo-crates-version cargo-crates-test docs-check

ARGS ?= --help
VERSION ?=
RELEASE_SCRIPT := ./scripts/release.ps1

# Use the Codex PowerShell 7 runtime when Windows does not expose pwsh on PATH.
ifndef POWERSHELL
ifeq ($(OS),Windows_NT)
CODEX_PWSH := $(wildcard $(USERPROFILE)/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe)
ifneq ($(CODEX_PWSH),)
POWERSHELL := "$(CODEX_PWSH)"
else
POWERSHELL := pwsh
endif
else
POWERSHELL := pwsh
endif
endif

# Run the development CLI. Override ARGS to pass CLI arguments.
dev:
	cargo run --locked --bin truss-rs -- $(ARGS)

# Run the optimized CLI with ARGS.
prod:
	cargo run --release --locked --bin truss-rs -- $(ARGS)

# Build all workspace packages in release mode.
build:
	cargo build --workspace --release --locked

# Run all workspace tests.
test:
	cargo test --workspace --locked

# Show package metadata and the planned publishing order.
cargo-crates-info:
	$(POWERSHELL) -NoProfile -NonInteractive -File $(RELEASE_SCRIPT) -Action Info

# Check release metadata and local credential-file privacy without reading its contents.
cargo-crates-check:
	$(POWERSHELL) -NoProfile -NonInteractive -File $(RELEASE_SCRIPT) -Action Check

# Build and inspect package archives and verify the packaged CLI.
cargo-crates-package:
	$(POWERSHELL) -NoProfile -NonInteractive -File $(RELEASE_SCRIPT) -Action Package

# Run the complete read-only release rehearsal. No API key is required.
cargo-crates-dry-run:
	$(POWERSHELL) -NoProfile -NonInteractive -File $(RELEASE_SCRIPT) -Action DryRun

# Publish all crates and create the release tag and GitHub Release.
cargo-crates-publish:
	$(POWERSHELL) -NoProfile -NonInteractive -File $(RELEASE_SCRIPT) -Action Publish

# Resume an interrupted release after rechecking saved package progress.
cargo-crates-resume:
	$(POWERSHELL) -NoProfile -NonInteractive -File $(RELEASE_SCRIPT) -Action Resume

# Prepare a coordinated version update without committing it.
cargo-crates-version:
	$(POWERSHELL) -NoProfile -NonInteractive -File $(RELEASE_SCRIPT) -Action Version -Version $(VERSION)

# Run mocked authentication, preflight, publishing, and recovery tests.
cargo-crates-test:
	$(POWERSHELL) -NoProfile -NonInteractive -File ./scripts/tests/run-all.ps1

# Lint, type-check, and build the documentation website.
docs-check:
	$(POWERSHELL) -NoProfile -NonInteractive -File $(RELEASE_SCRIPT) -Action Docs
