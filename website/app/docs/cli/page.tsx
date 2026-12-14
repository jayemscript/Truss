import type { Metadata } from "next";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";
import { Code } from "@/components/code-block";
import { commands } from "@/lib/content";
export const metadata: Metadata = { title: "CLI reference" };
export default function Page() {
  return (
    <DocsArticle
      path="/docs/cli"
      title="CLI reference"
      description="Commands in the v0.1.0 truss-rs-cli package. Its installed binary is named truss."
    >
      <Section title="Commands">
        <div className="command-table">
          <table>
            <thead>
              <tr>
                <th>Command</th>
                <th>Description</th>
              </tr>
            </thead>
            <tbody>
              {commands.map((x) => (
                <tr key={x.command}>
                  <td>{x.command}</td>
                  <td>{x.description}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <p>
          Install the package from this repository with <code>cargo install --path . --locked</code>.
          Registry installation with <code>cargo install truss-rs-cli</code> is planned and will be available after publication.
        </p>
      </Section>
      <Section title="Create a project">
        <Code code={"truss new my-api"} />
        <p>
          Names start with an ASCII letter and may contain letters, numbers,
          hyphens and underscores. Truss will not overwrite an existing nonempty
          destination.
        </p>
      </Section>
      <Section title="Generate and run">
        <Code code={"truss new my-api --run"} />
        <p>
          This creates the starter project, then runs it through Cargo. Stop the
          server with Ctrl+C.
        </p>
      </Section>
      <Section title="Make commands">
        <p>
          GNU Make is optional. The repository and generated app both provide
          dev, prod, build and test targets. Root targets accept CLI arguments
          with <code>make dev ARGS=&quot;--version&quot;</code>.
        </p>
      </Section>
      <Section title="Planned CLI">
        <p>
          <span className="wip-label">WIP · v0.2.0</span> A module generator is
          planned. Its command and behavior may evolve before release.
        </p>
      </Section>
    </DocsArticle>
  );
}
