import { TableOfContents } from "@/components/layout/table-of-contents";
import { nav } from "@/lib/navigation";
import Link from "next/link";

const toc: Record<string, string[]> = {
  "/docs/getting-started": ["Prerequisites", "Install Truss", "Generate and run", "Check the endpoint", "Configure the listener", "Optional Make commands"],
  "/docs/concepts": ["What Truss gives you today", "A route in the generated app", "Project structure", "Coming in later releases"],
  "/docs/cli": ["Commands", "Create a project", "Generate and run", "Make commands", "Planned CLI"],
  "/docs/roadmap": ["Release overview"],
};

export function DocsArticle({ path, title, description, children }: { path: string; title: string; description: string; children: React.ReactNode }) {
  const index = nav.findIndex((item) => item.href === path);
  const previous = nav[index - 1];
  const next = nav[index + 1];
  return <div className="docs-grid"><article className="docs-article"><header className="article-heading"><div className="eyebrow"><span>TRUSS DOCUMENTATION</span><span className="eyebrow-divider" /><span>v0.1.0</span></div><h1>{title}</h1><p>{description}</p></header><div className="article-body">{children}</div><nav className="article-pagination" aria-label="Documentation pages">{previous ? <Link href={previous.href}><span>← Previous</span><strong>{previous.title}</strong></Link> : <span />}{next && <Link className="next-page" href={next.href}><span>Next →</span><strong>{next.title}</strong></Link>}</nav></article><TableOfContents items={toc[path] ?? []} /></div>;
}
