import Link from "next/link";
import { FiArrowUpRight, FiCircle, FiClock } from "react-icons/fi";
import { getRoadmap } from "@/lib/content";
import { StatusBadge } from "@/components/ui/status-badge";

export function RoadmapPreview() {
  const releases = getRoadmap().slice(0, 4);
  return <section className="roadmap-preview page-frame"><div className="roadmap-preview-head"><div><span className="section-overline">BUILT IN THE OPEN</span><h2>What comes next.</h2><p>Planned work, straight from the project roadmap.</p></div><Link href="/docs/roadmap" className="button button-outline">Full roadmap <FiArrowUpRight /></Link></div><div className="roadmap-cards">{releases.map((release, index) => <article key={release.version} className={`roadmap-card ${index === 0 ? "roadmap-current" : ""}`}><div className="roadmap-card-meta"><span className="roadmap-version">{release.version}</span>{index === 0 ? <StatusBadge tone="available">Available</StatusBadge> : <span className="planned-mini"><FiClock /> Planned</span>}</div><h3>{release.title}</h3><p>{release.description}</p><div className="roadmap-progress"><span style={{ width: index === 0 ? "100%" : `${Math.max(18, 76 - index * 13)}%` }} /></div><div className="roadmap-card-bottom"><span>{index === 0 ? "SHIPPED FROM SOURCE" : "PLANNED · WIP"}</span><FiCircle /></div></article>)}</div></section>;
}
