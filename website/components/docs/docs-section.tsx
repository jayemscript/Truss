import { FiArrowUpRight } from "react-icons/fi";

export function Section({ title, children }: { title: string; children: React.ReactNode }) {
  const id = title.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/(^-|-$)/g, "");
  return <section id={id} className="doc-section"><h2><a href={`#${id}`}>{title}<FiArrowUpRight aria-hidden="true" size={15} /></a></h2><div className="section-content">{children}</div></section>;
}
