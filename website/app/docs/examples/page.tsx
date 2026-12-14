import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";

export const metadata: Metadata = { title: "Examples" };

export default function Page() {
  return <DocsArticle path="/docs/examples" title="Examples" description="Explore a modular application, an independent feature crate and a standalone Axum starter.">
    <Section title="Modular application"><p>The repository&apos;s modular consumer combines a local health module, a Messages feature crate, a direct Axum route and Tower middleware.</p><Code language="text" code={'GET /health   → local application module\nGET /messages → independent feature module\nGET /plain    → directly mounted Axum route'} /></Section>
    <Section title="Standalone Axum application"><p>Standalone mode preserves the original simple Axum starter. It has a JSON health endpoint, configurable listener, tracing and graceful shutdown, without the Truss module system.</p><Code code={'truss-rs new my-api --standalone\ncd my-api\ncargo run'} /></Section>
    <Section title="Try the examples"><p>Both example packages are local and set <code>publish = false</code>. Run the modular example from its manifest path with Cargo.</p><Code code={'cargo test --manifest-path examples/modular-app/Cargo.toml --locked\ncargo run --manifest-path examples/modular-app/Cargo.toml --locked'} /><p>To test a release archive, use the publishing guide&apos;s temporary local package overrides rather than adding repository paths to generated application templates.</p></Section>
  </DocsArticle>;
}
