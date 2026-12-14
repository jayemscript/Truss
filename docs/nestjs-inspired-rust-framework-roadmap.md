# Roadmap for a NestJS-Inspired Rust Backend Framework

Build a Rust framework and CLI on top of Axum, Tokio, and Tower. The first release generates a runnable backend. Later releases add feature modules, dependency injection, controller attributes, the HTTP request lifecycle, and support for WebSocket and message-based applications.

Use this roadmap as a release checklist. Evolve one reference application from a health endpoint into a small mailer API. Use an in-memory mailer for tests, then add a queue-backed worker when the transport adapter is ready. This gives each framework feature a real application to prove it works.

## Release overview

| Version | What you ship | What a developer can do |
| --- | --- | --- |
| `v0.1.0` | CLI and starter project | Generate and run an Axum backend |
| `v0.2.0` | Framework core and feature modules | Organize a backend into modules and mount controllers |
| `v0.3.0` | Dependency injection container | Resolve providers across modules and replace them in tests |
| `v0.4.0` | Controller and module attributes | Declare routes, modules, and injectable services with Rust attributes |
| `v0.5.0` | HTTP request lifecycle | Apply guards, pipes, interceptors, and error filters |
| `v0.6.0` | Configuration, testing, and OpenAPI | Ship and test a documented API with production defaults |
| `v0.7.0` | Advanced modules and provider lifetimes | Configure reusable modules and use request-scoped providers |
| `v0.8.0` | WebSocket gateways and application events | Use shared services from HTTP and WebSocket handlers |
| `v0.9.0` | Microservice transport and headless runtime | Run standalone workers and consume broker messages |
| `v1.0.0-rc.1` | Compatibility and release candidate | Migrate a generated app and verify it against the candidate |
| `v1.0.0` | Stable framework and CLI | Build HTTP, gateway, worker, and hybrid apps on documented APIs |
| `v1.x` | Optional integrations and more adapters | Add features through crates that fit the application |

## v0.1.0 — CLI and one-command starter

- [ ] Build a CLI with `new <app>`, `--help`, and `--version`. Publish the binary crate when the starter is ready.
- [ ] Ship an embedded template with `Cargo.toml`, `src/main.rs`, a route module, `.gitignore`, and a README. Use Axum, Tokio, Serde, and tracing.
- [ ] Generate `GET /health` with a JSON response, configurable host and port, and graceful shutdown.
- [ ] Validate the project name, prevent writes into an existing nonempty project, and report file errors clearly.
- [ ] Support `new <app> --run` to generate the app and start it through Cargo.

**Release when** a clean installation can generate a project, build it, and return HTTP 200 from `/health`. Verify the normal workflow on Windows and Linux.

## v0.2.0 — App bootstrap, modules, and controllers

- [ ] Add a library crate for app bootstrap and an Axum adapter that produces a router. Allow applications to mount plain Axum routes and Tower layers alongside framework routes.
- [ ] Add a module builder with explicit imports, controllers, provider declarations, and exports. Start with ordinary Rust types and functions.
- [ ] Add controller builders with route prefixes and HTTP method registration. Support Axum path, query, header, and JSON extraction.
- [ ] Validate the module graph and detect conflicting route registrations before the server starts.
- [ ] Add `generate module <name>` to create the default module, controller, and service files and register the module in a generated project.
- [ ] Wire dependencies through constructors in the reference app while the container is being built.

**Release when** one application can mount independent `HealthModule` and `MessagesModule` features and start with a single app bootstrap call.

## v0.3.0 — Dependency injection container

- [ ] Key providers by type, with explicit typed tokens for named bindings or trait-backed services. Document how to bind a trait to an implementation, such as `Arc<dyn Mailer>`.
- [ ] Support prebuilt values, constructor registrations, synchronous and asynchronous factories, and aliases. Start with one shared instance per container.
- [ ] Resolve private providers within their module and exported providers through explicit imports. Define how duplicate or ambiguous bindings are rejected.
- [ ] Validate missing bindings and dependency cycles before listening. Include the module and dependency chain in the error.
- [ ] Add fallible startup hooks and orderly shutdown hooks. Clean up initialized resources if a later provider fails to start.
- [ ] Add provider overrides that apply before resolution so tests can replace the mailer or repository.

**Release when** the messages module resolves an exported mailer, a test replaces it, and invalid registrations produce a startup error that names the offending provider.

## v0.4.0 — Rust attributes for modules and controllers

- [ ] Add a separate procedural macro crate for `#[module]`, `#[controller]`, method attributes such as `#[get]` and `#[post]`, and `#[derive(Injectable)]` for supported constructors or fields.
- [ ] Have the macros generate registrations for the runtime API from v0.2 and v0.3. Modules and controllers built either way should compose in the same application.
- [ ] Support typed handler inputs, async handlers, and `Result` responses. Combine route metadata with the handler registration so later features can use it.
- [ ] Add compile-pass and compile-fail cases for invalid paths, unsupported signatures, and incorrect attribute arguments. Use startup checks for graph errors that depend on app composition.

**Release when** the mailer API can use attributes for its controller and module while an explicitly registered Axum route runs alongside it.

## v0.5.0 — HTTP request lifecycle

- [ ] Integrate Tower middleware and add typed request context for request IDs, route metadata, and the authenticated principal.
- [ ] Add guards for authentication and authorization decisions, pipes for input parsing or validation, interceptors for wrapping handler execution, and error filters for mapping typed failures to responses.
- [ ] Define global, controller, and route binding rules. Document ordering, short-circuit behavior, and handling of errors from extractors, guards, pipes, and handlers.
- [ ] Make the happy-path order explicit and testable: middleware → guards → interceptor entry → pipes → handler → interceptor exit. Specify which failures reach error filters and how Axum and Tower rejections enter the pipeline.
- [ ] Add a consistent error response format and ensure unexpected internal errors return a generic response while retaining diagnostic context in logs.
- [ ] Support typed route metadata for application-defined behavior such as public routes or permissions.

**Release when** tests cover successful requests, guard denials, invalid payloads, handler errors, and the ordering of global and route-level components.

## v0.6.0 — Configuration, OpenAPI, and testing tools

- [ ] Add typed configuration, documented file and environment precedence, and startup validation. Integrate request tracing and graceful shutdown with a configurable drain period.
- [ ] Add response serialization helpers, request validation helpers, and a documented approach for API versioning. Start with URI-based versions.
- [ ] Add an optional OpenAPI integration that reuses registered route metadata and explicit Rust schemas for generated paths, payloads, and responses.
- [ ] Ship a test application builder with provider overrides, direct router requests, and lifecycle cleanup. Include one socket-level integration example.
- [ ] Add examples for liveness, readiness, CORS, request limits, and timeouts. Use existing Tower layers where possible.

**Release when** CI can generate the reference app, test its authorization and validation, and verify that its OpenAPI document describes the routes it serves.

## v0.7.0 — Advanced modules and provider lifetimes

- [ ] Add configurable module builders for reusable integrations. Support two configurations of the same module in an application using explicit instance identities and bindings where needed.
- [ ] Add transient providers per resolution and request-scoped providers shared within one request. Define scope propagation or reject singleton dependencies on request-scoped providers at startup.
- [ ] Test concurrent requests for scope isolation, including initialization and cleanup.
- [ ] Add module and provider introspection for debugging and a testing API for inspecting bindings. Keep exported providers as the primary way to share dependencies.

**Release when** two instances of a configured module can coexist and parallel requests receive isolated request-scoped instances while sharing application-wide providers.

## v0.8.0 — WebSocket gateways and application events

- [ ] Add an optional Axum WebSocket adapter for upgrades, connection lifecycle hooks, typed message routing, serialization, and protocol errors.
- [ ] Add gateway registration and attribute support after the explicit registration API works.
- [ ] Define connection and message contexts, their relationship to provider scopes, and which guards and interceptors apply at handshake and message time.
- [ ] Handle bounded outbound queues, slow clients, and graceful shutdown. Test connection cleanup and authorization boundary cases.
- [ ] Add a small in-process event API so an HTTP action can publish an event and a gateway can deliver a status update.

**Release when** the mailer API can submit a message over HTTP and an authorized WebSocket client can receive its status while using the same application services.

## v0.9.0 — Microservice transport and headless runtime

- [ ] Expose a headless bootstrap path so modules, DI, and lifecycle hooks work in CLI jobs, workers, and applications without an HTTP listener.
- [ ] Define an adapter contract for event consumers, typed message handlers, execution context, and shutdown. Start with one broker, such as NATS JetStream.
- [ ] Implement events first. Add request/reply with correlation IDs and bounded timeouts where the chosen transport supports it.
- [ ] Document acknowledgment, redelivery, retry limits, duplicate delivery, concurrency, backpressure, and failure handling. Make retry behavior explicit at the adapter boundary.
- [ ] Support standalone workers and hybrid HTTP-plus-worker processes. Exercise broker disconnects and in-flight work during shutdown.

**Release when** a standalone worker resolves the same modules as the HTTP app, processes a queued message, and behaves as documented when a delivery is repeated.

## v1.0.0-rc.1 — Compatibility and release candidate

- [ ] Inventory the public API across runtime, macros, CLI, and adapters. Freeze the surfaces intended for v1 and document the supported Rust version and feature combinations.
- [ ] Package the workspace crates and build generated apps against the packaged release, including a fixture upgraded from v0.9.
- [ ] Run the Windows and Linux CLI matrix, macro compile tests, provider scope tests, and HTTP, WebSocket, and broker integration tests.
- [ ] Publish a migration guide, extension author guide, and end-to-end examples for a minimal HTTP API and the hybrid mailer.
- [ ] Record runtime benchmarks and compare representative HTTP and DI workflows against a plain Axum baseline so framework overhead is visible.

**Release when** a clean checkout can run the documented workflows against the packaged release candidate and an existing example can be upgraded with the migration guide.

## v1.0.0 — Stable framework

- [ ] Publish compatible stable releases of the CLI, core, macros, HTTP adapter, and the adapters covered by the v1 compatibility policy.
- [ ] Guarantee the documented module visibility, provider lifetime, request lifecycle, and extension contracts across compatible v1 updates.
- [ ] Verify a fresh installation can generate and run an app using the published packages. Ship release notes, API docs, and upgrade instructions.

**Release when** the public CLI can generate a project that builds from the published crates and the HTTP, gateway, standalone worker, and hybrid examples pass against that release.

## v1.x — Optional ecosystem

- [ ] Add opt-in SQLx or SeaORM integrations, caching, scheduling, queue producers, and observability exporters as real applications need them.
- [ ] Add extra broker adapters and evaluate gRPC or GraphQL as separate integrations with their own context and compatibility rules.
- [ ] Expand CLI generators for resources and adapters after the underlying conventions are stable.

## Package layout and version policy

Grow the Cargo workspace as features land. Start with the CLI, then add core and HTTP crates at v0.2, a macro crate at v0.4, a test crate at v0.6, and separate transport crates in v0.8 and v0.9. Keep module registration and provider resolution independent of HTTP types so workers can share the same application core.

Tag the workspace and release tightly coupled crates together through v1.0. Use `0.minor.0` for each roadmap milestone and `0.minor.patch` for compatible fixes. Document any breaking change before v1. After v1, use patch releases for compatible fixes, minor releases for backward-compatible features, and major releases for breaking public API changes. Keep starter templates tied to the matching CLI and framework release so a generated project starts with a compatible set of dependencies.

## Design references

- [NestJS fundamentals and application techniques](https://docs.nestjs.com/techniques)
- [NestJS request lifecycle](https://docs.nestjs.com/faq/request-lifecycle)
- [NestJS execution context](https://docs.nestjs.com/fundamentals/execution-context)
- [Axum router composition](https://docs.rs/axum/latest/axum/routing/struct.Router.html)
- [Axum state extraction](https://docs.rs/axum/latest/axum/extract/struct.State.html)
