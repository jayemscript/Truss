import Link from "next/link";
import { TrussLogo } from "@/components/ui/logo";

export function Footer({ version }: { version: string }) {
  return <footer className="site-footer"><div className="footer-inner"><Link href="/" aria-label="Truss home"><TrussLogo /></Link><nav aria-label="Footer navigation"><Link href="/docs/getting-started">Documentation</Link><Link href="/docs/packages">Packages</Link><Link href="/docs/roadmap">Roadmap</Link><Link href="/docs/releases">Releases</Link><a href="https://github.com/jayemscript/Truss">GitHub</a></nav><span>Apache-2.0 · v{version}</span></div></footer>;
}
