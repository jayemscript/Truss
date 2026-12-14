"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { FiMenu, FiX } from "react-icons/fi";
import { useState } from "react";
import { nav } from "@/lib/navigation";
import { ThemeToggle } from "@/components/theme-toggle";
import { TrussLogo } from "@/components/ui/logo";

export function Header() {
  const path = usePathname();
  const [open, setOpen] = useState(false);
  return (
    <header className="site-header">
      <div className="header-inner">
        <Link href="/" aria-label="Truss home" className="brand"><TrussLogo /></Link>
        {path.startsWith("/docs") ? <div className="docs-header-tag"><span /> Docs · v0.1.0</div> : <nav className="top-nav" aria-label="Main navigation">
          {nav.map((item) => <Link aria-current={path === item.href ? "page" : undefined} key={item.href} href={item.href} className="nav-link">{item.title}{item.status && <span className="nav-status">{item.status}</span>}</Link>)}
        </nav>}
        <div className="header-tools">
          <a className="github-link" href="https://github.com/jayemscript/Truss" target="_blank" rel="noreferrer"><span>GitHub</span><span aria-hidden="true">↗</span></a>
          <ThemeToggle />
          {!path.startsWith("/docs") && <button className="mobile-menu-toggle" aria-label={open ? "Close menu" : "Open menu"} aria-expanded={open} onClick={() => setOpen(!open)}>{open ? <FiX /> : <FiMenu />}</button>}
        </div>
      </div>
      {open && !path.startsWith("/docs") && <nav className="mobile-nav" aria-label="Mobile navigation">{nav.map((item) => <Link onClick={() => setOpen(false)} key={item.href} href={item.href} aria-current={path === item.href ? "page" : undefined}>{item.title}{item.status && <span className="nav-status">{item.status}</span>}</Link>)}</nav>}
    </header>
  );
}
