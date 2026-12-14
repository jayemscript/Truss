import type { Metadata } from "next";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";
import { Code } from "@/components/code-block";
import { getReleaseMetadata } from "@/lib/content";

export const metadata: Metadata = { title: "Getting started" };

export default function Page() {
  const { version, publication } = getReleaseMetadata();
  return (
    <DocsArticle path="/docs/getting-started" title="Getting started" description={`Install the Truss ${version} CLI, generate an application and run its health endpoint.`}>
      <Section title="Prerequisites"><p>Install Rust and Cargo. GNU Make is optional. The generated application runs locally and does not require a Truss account.</p></Section>
      <Section title="Install Truss from source">
        <p>The <code>truss-rs-cli</code> package provides the <code>truss-rs</code> executable. Crates.io installation is currently marked <strong>{publication.status.toLowerCase()}</strong>. Until publication, install from a checkout.</p>
        <p>From the Truss repository root, install the CLI with:</p><Code code={'cargo install --path . --locked\ntruss-rs --version'} />
      </Section>
      <Section title="Generate an application"><p>The default starter uses Truss modules. Use the generated project from its own directory.</p><Code code={'truss-rs new my-api\ncd my-api\ncargo run'} /><p>To generate and launch in one step, run <code>truss-rs new my-api --run</code>.</p></Section>
      <Section title="Run the health check"><p>The generated application listens on <code>127.0.0.1:3000</code> by default. Its health route returns a JSON status.</p><Code code={'curl http://127.0.0.1:3000/health\n# {"status":"ok"}'} /></Section>
      <Section title="Standalone Axum mode"><p>Choose standalone mode when you want a plain Axum starter without Truss module APIs.</p><Code code={'truss-rs new my-api --standalone\ncd my-api\ncargo run'} /></Section>
      <Section title="Published packages"><p>All packages remain labeled pending until a release confirms registry availability. Check the <a href="/docs/packages">package catalog</a> before using a registry install command.</p><Code code={'cargo install --path . --locked\n# After publication:\ncargo install truss-rs-cli --locked'} /></Section>
    </DocsArticle>
  );
}
