import type { Metadata } from "next";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";
import { Code } from "@/components/code-block";
import { commands, getReleaseMetadata } from "@/lib/content";

export const metadata: Metadata = { title: "CLI reference" };

export default function Page() {
  const { version, publication } = getReleaseMetadata();
  return (
    <DocsArticle path="/docs/cli" title="CLI reference" description={`Commands provided by truss-rs-cli ${version}. The installed executable is named truss-rs.`}>
      <Section title="Commands"><div className="command-table"><table><thead><tr><th>Command</th><th>Description</th></tr></thead><tbody>{commands.map((item) => <tr key={item.command}><td><code>{item.command}</code></td><td>{item.description}</td></tr>)}</tbody></table></div><p>Install from the repository root with <code>cargo install --path . --locked</code>. Registry installation is {publication.status.toLowerCase()}.</p></Section>
      <Section title="Create a project"><Code code={'truss-rs new my-api'} /><p>Project names start with an ASCII letter and may contain letters, numbers, hyphens and underscores. The generator protects existing nonempty destinations.</p></Section>
      <Section title="Run a project"><Code code={'truss-rs new my-api --run'} /><p>The command creates the selected starter and starts it through Cargo. Stop the server with Ctrl+C.</p></Section>
      <Section title="Generate a module"><Code code={'truss-rs generate module messages\n# or\ntruss-rs g module messages'} /><p>Module generation is supported in generated modular applications. It creates the feature files and registers the module while preserving code outside generated registration sections.</p></Section>
      <Section title="Standalone mode"><Code code={'truss-rs new my-api --standalone\ntruss-rs new my-api --standalone --run'} /><p>This mode creates the Axum starter without the Truss module system.</p></Section>
      <Section title="Names and destinations"><p>Names are normalized for Rust module names, type names and route paths. Invalid identifiers, reserved names, duplicate modules and unsupported project layouts produce an error before existing files are overwritten.</p></Section>
    </DocsArticle>
  );
}
