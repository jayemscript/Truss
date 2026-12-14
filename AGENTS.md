# Truss repository instructions

Truss is a NestJS-inspired Rust backend framework and CLI built on Axum, Tokio, and Tower. The v0.2.0 workspace contains the CLI, framework facade, HTTP-independent module contracts, and Axum adapter. Later milestones introduce managed providers, controller attributes, the HTTP request lifecycle, and additional transports.

## Start with the requested milestone

- Read [the versioned roadmap](/docs/nestjs-inspired-rust-framework-roadmap.md), then inspect the workspace, current changes, and existing conventions. Use the milestone requested by the user. If no milestone is specified and the task is to continue implementation, start with the earliest unfinished roadmap milestone.
- Use the roadmap's completion criteria to define the work. Keep later milestones out of the current patch unless the user requests them or a small, necessary dependency belongs in the patch.
- Implement through the project's normal entry points. For the CLI, verify what a developer actually gets from the generated project. For the framework, exercise the public API from a consumer or the reference app.
- Resolve routine implementation choices and continue through verification. Preserve unrelated user changes and existing public behavior outside the requested scope.

## Split large work across sessions

If the plan is too large for one session, split it into independent session tasks with clear dependencies and scope. Use sub-agents for work that can proceed independently. Run dependent tasks in order and give parallel tasks separate file ownership or isolated worktrees.

Each session task must specify:

- **Milestone and outcome** — a single verifiable deliverable.
- **Scope** — the crates, files, or interfaces it owns and the work outside its scope.
- **Dependencies** — required predecessor tasks, contracts, or decisions. Mark which work can run in parallel.
- **Acceptance criteria** — behavior to demonstrate and the commands or checks that verify it.
- **Handoff** — changed files, decisions, verification results, known blockers, and the next unblocked task.

For a multi-session milestone, record this breakdown in the active plan or repository task tracker so another session can resume from the current state. Update it after each completed task. Use the current session to complete the next unblocked work and continue while there is room.

## Delegate and integrate

- The lead agent owns the plan, shared interfaces, integration, and final verification. Establish any shared contract before assigning tasks that depend on it.
- Give each sub-agent its slice, relevant roadmap section, allowed write paths, and checks. Ask for changes, verification results, and blockers in the handoff.
- Delegate independent implementation, research, or read-only review. Keep edits to shared files such as the root `Cargo.toml` and `Cargo.lock` under one owner at a time.
- Review sub-agent changes, integrate them in dependency order, and run the affected checks against the combined result. Treat a sub-agent's successful checks as evidence for its slice.
- If sub-agent tools are unavailable, keep the same task boundaries and complete the work sequentially.

For example, in `v0.1.0`, agree on the CLI flags and generated file layout first. One sub-agent can build and run the starter template while another implements the CLI argument parser against that contract. The lead integrates generation and verifies the full CLI-to-HTTP flow.

## Framework implementation conventions

- Reuse Axum for routing and extractors, Tower for layers, and Tokio for async execution. Preserve a direct Axum integration path.
- Keep module registration and provider resolution independent of HTTP types as those features are introduced. Implement explicit Rust registration before adding procedural macros. Have macros generate calls to the same runtime API.
- Use constructors and typed dependencies. Keep provider visibility and lifetimes explicit. Report missing or cyclic bindings with their dependency chain when container support lands.
- Reuse workspace dependencies and existing code. Introduce crates, feature flags, or abstractions when the active milestone uses them.
- Keep generated projects self-contained and compatible with the CLI release that created them. Generated projects should build outside the Truss checkout.
- Write concise Rustdoc for public APIs and short comments for non-obvious behavior. Avoid comments that only restate the code.

## Verify and hand off

- Follow the repository's existing checks. For Rust changes, use targeted Cargo checks or tests during development, then run the applicable workspace checks for the final change. Typical commands are `cargo fmt --all -- --check`, `cargo check --workspace`, and `cargo test --workspace`. Run Clippy when it is part of the repository's checks.
- For CLI or template changes, generate a fresh app in a temporary directory, build and start it, and exercise the expected endpoint or command. For a milestone with OS-specific criteria, test the available platforms and report any that still require CI verification.
- For changes to DI, macros, request handling, or transports, include the positive and failure-path checks relevant to the active milestone.
- Mark a roadmap item complete after its acceptance criteria pass. Report what changed, which checks ran, and anything still blocked or unverified. Publishing crates and pushing release tags require an explicit release request.

## Workspace packages and releases

- Keep official v0.2.0 packages on the shared workspace version. Keep examples unpublished and outside the workspace release set.
- Verify package archives with Cargo's normal checks. Do not use `--no-verify` or `--allow-dirty` for release packaging or publishing.
- Generated modular applications must build outside this checkout using only package dependencies. Keep local packaged dependency overrides outside distributed templates.
- Use the PowerShell release manager through its documented Make targets. It reads the local ignored `crates-api-key.txt` only for live publishing and resume. Never print, store, package, or commit credentials.
- Live publishing requires an explicit release request and a clean `main` branch matching `origin/main`. The workflow must stop before upload if release metadata or authentication checks fail.
- Keep pnpm's store outside the repository. Do not create `.pnpm-store`, unnecessary caches, logs, or temporary artifacts in the checkout.
