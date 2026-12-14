import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";
import { getCurrentReleaseNotes, getReleaseMetadata } from "@/lib/content";

export const metadata: Metadata = { title: "Releases" };

export default function Page() {
  const { publication } = getReleaseMetadata();
  const current = getCurrentReleaseNotes();
  return <DocsArticle path="/docs/releases" title="Releases" description="Version history and package availability for the Truss framework.">
    <Section title="Publication status"><p>Current package release status: <strong>{publication.status}</strong>. The site reports each crate as published only after its name is added to the publication status file following registry verification.</p><p>Maintainer authentication and release recovery instructions remain in the repository&apos;s <a href="https://github.com/jayemscript/Truss/blob/main/docs/publishing/README.md">publishing guide</a>.</p></Section>
    <Section title="Version history"><h3>v{current.version}{current.date ? ` · ${current.date}` : ""}</h3>{current.highlights.length ? <ul>{current.highlights.map((highlight) => <li key={highlight}>{highlight}</li>)}</ul> : <p>The changelog entry for this release has not been added yet.</p>}<p>v0.1.0 remains available from source. See the <a href="/docs/roadmap">roadmap</a> for milestone status.</p></Section>
    <Section title="Install from crates.io"><p>Once publication is confirmed, install the CLI and create a modular application:</p><Code code={'cargo install truss-rs-cli --locked\ntruss-rs new my-api\ncd my-api\ntruss-rs generate module messages\ncargo run'} /><p>For source installation while publication is pending, follow <a href="/docs/getting-started">Getting started</a>.</p></Section>
    <Section title="Maintainer publishing guide"><p>Operational release instructions, including credential setup and recovery, belong in the repository guide and are linked above. The public documentation does not contain registry credentials.</p></Section>
  </DocsArticle>;
}
