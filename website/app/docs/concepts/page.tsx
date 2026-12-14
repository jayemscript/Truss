import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";

export const metadata: Metadata = { title: "Concepts" };

export default function Page() {
  return (
    <DocsArticle
      path="/docs/concepts"
      title="Concepts"
      description="Learn how Truss will organize framework code, applications, and third-party extensions."
    >
      <Section title="Truss today">
        <p>The v0.1.0 CLI creates a standalone Axum application. Axum handles HTTP routing, Tokio runs the asynchronous server, Serde serializes JSON, and tracing reports server activity. Framework crates and public module APIs are planned for v0.2.0.</p>
      </Section>
      <Section title="Cargo packages and crates">
        <p>A Cargo package is a project described by a <code>Cargo.toml</code>. A package can contain library and binary crates. A published library package is added as a Cargo dependency, then imported in Rust by its library target name.</p>
        <p>Truss plans to publish the <code>truss-rs</code> package with its library target named <code>truss</code>. The planned application import is:</p>
        <Code language="rust" code={'use truss::prelude::*;'} />
        <p>These package names are planned and have not been published. The existing CLI package is <code>truss-rs-cli</code>, and its executable is <code>truss</code>.</p>
      </Section>
      <Section title="Planned workspace">
        <p>The CLI stays at the repository root. Framework libraries will be added under <code>crates/</code> as each release needs them.</p>
        <Code language="text" code={'Truss/\n├── Cargo.toml          # workspace and current CLI package\n├── src/                 # CLI and embedded starter\n└── crates/\n    ├── truss-rs/        # public application facade\n    ├── truss-rs-core/   # framework contracts\n    └── truss-rs-axum/   # Axum integration'} />
        <p>The core package will stay independent of HTTP. The facade will re-export common types and provide the planned <code>truss::prelude</code>. Axum support will be available by default through the HTTP adapter.</p>
      </Section>
      <Section title="External feature crates">
        <p>From v0.2.0, another library crate will be able to implement a Truss feature module through public Rust APIs and register it in an application. The reference example will compose its local <code>HealthModule</code> with an independently authored <code>MessagesModule</code>.</p>
        <p>Extensions use regular Cargo dependencies and explicit registration. Their authors control their package names and releases. Names such as <code>acme-truss-mailer</code> are examples only. Dynamic plugin loading is outside the plan.</p>
        <span className="wip-label">WIP · V0.2.0</span>
      </Section>
      <Section title="Routes in the v0.1.0 starter">
        <Code language="rust" code={'#[derive(Serialize)]\nstruct HealthResponse { status: &\'static str }\n\nasync fn health() -> Json<HealthResponse> {\n    Json(HealthResponse { status: "ok" })\n}\n\npub fn router() -> Router {\n    Router::new().route("/health", get(health))\n}'} />
      </Section>
      <Section title="Package versioning">
        <p>Official framework packages are planned to share milestone versions through v1.0. Optional integrations will remain separate packages. Package names must be rechecked before publication. See the per-release roadmap for the proposed package list and dependencies.</p>
      </Section>
    </DocsArticle>
  );
}
