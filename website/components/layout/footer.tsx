import Link from "next/link";
import { TrussLogo } from "@/components/ui/logo";

export function Footer() {
  return <footer className="site-footer"><div className="footer-inner"><Link href="/" aria-label="Truss home"><TrussLogo /></Link><nav aria-label="Footer navigation"><Link href="/docs/getting-started">Documentation</Link><Link href="/docs/roadmap">Roadmap</Link><a href="https://github.com/jayemscript/Truss">GitHub</a><a href="https://github.com/jayemscript/Truss/blob/main/CHANGELOG.md">Changelog</a></nav><span>Apache-2.0 · v0.1.0</span></div></footer>;
}
