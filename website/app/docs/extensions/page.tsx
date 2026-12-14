import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";

export const metadata: Metadata = { title: "Extensions" };

export default function Page() {
  return <DocsArticle path="/docs/extensions" title="Extensions" description="Build an independent Rust crate that registers a Truss feature module.">
    <Section title="Create an extension crate"><p>An extension is a regular Cargo library. Choose and publish its package name independently. The examples in the repository demonstrate a separate Messages feature crate.</p><Code language="toml" code={'[dependencies]\ntruss-rs = "0.2"'} /><p>The Truss package registry release remains pending. Use the repository&apos;s consumer example while package publication is pending.</p></Section>
    <Section title="Implement a module"><p>Implement the public module contract from <code>truss-rs-core</code>. Add imports for the module dependencies and declare any typed services the extension exposes.</p><Code language="rust" code={'pub struct MessagesModule;\n\nimpl Module for MessagesModule {\n    fn metadata(&self) -> ModuleMetadata {\n        ModuleMetadata::new("messages")\n    }\n}'} /></Section>
    <Section title="Register an extension"><p>The application owns explicit registration. Add the extension module to the same application builder as local modules, then construct the Axum router.</p><Code language="rust" code={'let app = AppBuilder::new()\n    .module(HealthModule)\n    .module(MessagesModule)\n    .build()?;'} /></Section>
    <Section title="Keep HTTP optional"><p>Depend on the HTTP adapter only when the extension supplies controllers. Modules and metadata in the core package stay independent of HTTP types. Dynamic plugin loading is outside the current roadmap.</p></Section>
  </DocsArticle>;
}
