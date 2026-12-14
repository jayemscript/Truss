import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";

export const metadata: Metadata = { title: "Concepts" };

export default function Page() {
  return (
    <DocsArticle path="/docs/concepts" title="Concepts" description="How Truss applications combine modules, controllers, services and the Axum ecosystem.">
      <Section title="The application"><p>A Truss application has a small composition root. It registers modules, builds the application router and starts the HTTP server. The generated project owns this code, so application setup remains visible and editable.</p><Code language="rust" code={'use truss::prelude::*;\n\nlet router = AppBuilder::new()\n    .module(HealthModule)\n    .build()?;'} /></Section>
      <Section title="Modules"><p>A module groups a feature and declares its name and module dependencies. The core module graph validates registrations and reports missing imports or cycles before serving requests.</p><p>See <a href="/docs/modules">Modules</a> for the declaration and registration guide.</p></Section>
      <Section title="Controllers and routes"><p>Controllers group HTTP routes under a prefix. Route declarations provide metadata used during startup validation, while handlers keep Axum extractors and response types.</p><p>See <a href="/docs/controllers">Controllers</a> for route composition and conflict behavior.</p></Section>
      <Section title="Services"><p>Services are ordinary Rust values. Applications connect dependencies explicitly through constructors, keeping ownership and lifetimes visible in application code.</p><p>Automatic provider resolution and container-managed lifetimes are planned for a later milestone. See <a href="/docs/services">Services</a>.</p></Section>
      <Section title="Package boundaries"><p><code>truss-rs-core</code> owns HTTP-independent module contracts. <code>truss-rs-axum</code> integrates those contracts with Axum. <code>truss-rs</code> provides the application-facing facade and prelude. The <code>truss-rs-cli</code> package installs the <code>truss-rs</code> command.</p><p>The current release is still pending publication. See the <a href="/docs/packages">package catalog</a>.</p></Section>
      <Section title="Roadmap status"><p>Procedural macros, dependency injection, request lifecycle hooks and optional transports are future work. The <a href="/docs/roadmap">roadmap</a> tracks their milestones and completion status.</p></Section>
    </DocsArticle>
  );
}
