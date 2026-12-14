import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { PackageCatalog } from "@/components/docs/package-catalog";
import { Section } from "@/components/docs/docs-section";
import { getReleaseMetadata } from "@/lib/content";

export const metadata: Metadata = { title: "Packages" };

export default function Page() {
  const { publication } = getReleaseMetadata();
  return <DocsArticle path="/docs/packages" title="Packages" description="The Truss framework is split into small packages with clear responsibilities.">
    <Section title="Official packages"><PackageCatalog /></Section>
    <Section title="Feature availability"><p>The release status is <strong>{publication.status}</strong>. Installation examples stay marked pending until publication is confirmed for each package.</p><p>The two example packages in the repository are unpublished examples. They are not part of the official crate catalog.</p></Section>
    <Section title="Add Truss to an application"><p>After publication, add the facade package and import the prelude.</p><Code language="bash" code={'cargo add truss-rs'} /><Code language="rust" code={'use truss::prelude::*;'} /><p>Until then, use the repository source workflow described in <a href="/docs/getting-started">Getting started</a>.</p></Section>
  </DocsArticle>;
}
