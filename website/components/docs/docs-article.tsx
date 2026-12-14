import { TableOfContents } from "@/components/layout/table-of-contents";
import { nav } from "@/lib/navigation";
import Link from "next/link";

const toc: Record<string, string[]> = {
  "/docs/getting-started": ["Prerequisites", "Install Truss from source", "Try it outside the checkout", "Check the endpoint", "Configure the listener", "Optional Make commands"],
  "/docs/concepts": ["Truss today", "Cargo packages and crates", "Planned workspace", "External feature crates", "Routes in the v0.1.0 starter", "Package versioning"],
  "/docs/cli": ["Commands", "Create a project", "Generate and run", "Make commands", "Planned CLI"],
  "/docs/roadmap": ["Release overview"],
};

export function DocsArticle({ path, title, description, children }: { path: string; title: string; description: string; children: React.ReactNode }) {
  const index = nav.findIndex((item) => item.href === path);
  const previous = nav[index - 1];
  const next = nav[index + 1];
  return <div className="docs-grid"><article className="docs-article"><header className="article-heading"><div className="eyebrow"><span>TRUSS DOCUMENTATION</span><span className="eyebrow-divider" /><span>v0.1.0</span></div><h1>{title}</h1><p>{description}</p></header><div className="article-body">{children}</div><nav className="article-pagination" aria-label="Documentation pages">{previous ? <Link href={previous.href}><span>← Previous</span><strong>{previous.title}</strong></Link> : <span />}{next && <Link className="next-page" href={next.href}><span>Next →</span><strong>{next.title}</strong></Link>}</nav></article><TableOfContents items={toc[path] ?? []} /></div>;
}
