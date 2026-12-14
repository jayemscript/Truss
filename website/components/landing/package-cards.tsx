import Link from "next/link";
import { FiArrowUpRight } from "react-icons/fi";
import { getPackageCatalog, getReleaseMetadata } from "@/lib/content";
import { StatusBadge } from "@/components/ui/status-badge";

export function PackageCards() {
  const packages = getPackageCatalog();
  const { publication } = getReleaseMetadata();
  return <section className="package-showcase page-frame"><div className="section-intro"><div><span className="section-overline">THE PACKAGE FAMILY</span><h2>One framework.<br /><em>Clear boundaries.</em></h2></div><p>Use the facade for application development, or depend on the smaller contracts and Axum adapter directly.</p></div><div className="package-grid">{packages.map((item) => { const published = publication.publishedPackages.includes(item.name); return <article className="package-card" key={item.name}><div><code>{item.name}</code><StatusBadge tone={published ? "available" : "planned"}>{published ? "Published" : publication.status}</StatusBadge></div><p>{item.description}</p><small>v{item.version}</small></article>; })}</div><Link className="package-more" href="/docs/packages">Package details <FiArrowUpRight /></Link></section>;
}
