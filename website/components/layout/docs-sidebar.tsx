"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { nav } from "@/lib/navigation";
import { ReadingZoom } from "@/components/docs/reading-zoom";

export function DocsSidebar() {
  const path = usePathname();
  return <aside className="docs-sidebar"><div className="side-label">Documentation <span>v0.1.0</span></div><nav aria-label="Documentation navigation">{nav.map((item, index) => <Link key={item.href} href={item.href} aria-current={path === item.href ? "page" : undefined} className={`side-link ${path === item.href ? "active" : ""}`}><span className="side-index">0{index + 1}</span><span>{item.title}</span>{item.status && <span className="side-status">{item.status}</span>}</Link>)}</nav><ReadingZoom /><div className="sidebar-note"><span className="note-kicker">BUILD WITH TRUSS</span><p>A Rust starter that keeps Axum close and the boilerplate out of your way.</p><Link href="/docs/getting-started">Start building <span aria-hidden="true">↗</span></Link></div></aside>;
}
