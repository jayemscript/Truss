"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { nav } from "@/lib/navigation";
import { ReadingZoom } from "@/components/docs/reading-zoom";

export function DocsSidebar({ version }: { version: string }) {
  const path = usePathname();
  return <aside className="docs-sidebar"><div className="side-label">Documentation <span>v{version}</span></div><nav aria-label="Documentation navigation">{nav.map((item, index) => <Link key={item.href} href={item.href} aria-current={path === item.href ? "page" : undefined} className={`side-link ${path === item.href ? "active" : ""}`}><span className="side-index">{String(index + 1).padStart(2, "0")}</span><span>{item.title}</span></Link>)}</nav><ReadingZoom /><div className="sidebar-note"><span className="note-kicker">BUILD WITH TRUSS</span><p>Organize a Rust backend into modules while keeping Axum&apos;s routing and extractors available.</p><Link href="/docs/getting-started">Start building <span aria-hidden="true">↗</span></Link></div></aside>;
}
