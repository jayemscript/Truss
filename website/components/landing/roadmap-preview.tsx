import Link from "next/link";
import { FiArrowUpRight, FiCircle, FiClock } from "react-icons/fi";
import { getRoadmap } from "@/lib/content";
import { StatusBadge } from "@/components/ui/status-badge";

export function RoadmapPreview() {
  const releases = getRoadmap().slice(0, 4);
  return <section className="roadmap-preview page-frame"><div className="roadmap-preview-head"><div><span className="section-overline">BUILT IN THE OPEN</span><h2>What comes next.</h2><p>Release progress and planned work, from the roadmap.</p></div><Link href="/docs/roadmap" className="button button-outline">Full roadmap <FiArrowUpRight /></Link></div><div className="roadmap-cards">{releases.map((release) => <article key={release.version} className={`roadmap-card ${release.isCurrent ? "roadmap-current" : ""}`}><div className="roadmap-card-meta"><span className="roadmap-version">{release.version}</span>{release.isCurrent ? <StatusBadge tone="available">{release.status}</StatusBadge> : <span className="planned-mini"><FiClock /> {release.status}</span>}</div><h3>{release.title}</h3><p>{release.description}</p><div className="roadmap-card-bottom"><span>{release.packages}</span><FiCircle /></div></article>)}</div></section>;
}
