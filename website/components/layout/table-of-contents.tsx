export function TableOfContents({ items }: { items: string[] }) {
  return <aside className="docs-toc"><p className="side-label">On this page</p><nav aria-label="On this page">{items.map((title) => { const id = title.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/(^-|-$)/g, ""); return <a key={id} href={`#${id}`}>{title}</a>; })}</nav></aside>;
}
