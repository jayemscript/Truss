import { FiBox, FiLayers, FiZap } from "react-icons/fi";
import { Reveal } from "@/components/motion/reveal";

const features = [
  { icon: FiZap, index: "01", title: "Start with a command", text: "Generate a complete, runnable service without scaffolding boilerplate by hand.", tag: "CLI · AVAILABLE", accent: "peach" },
  { icon: FiLayers, index: "02", title: "Stand on Axum", text: "Keep the ecosystem you already know: Tokio, Tower, Serde, and direct Axum routes.", tag: "HTTP · AVAILABLE", accent: "blue" },
  { icon: FiBox, index: "03", title: "Grow into structure", text: "Modules, providers, controllers, and lifecycle tools are mapped out release by release.", tag: "FRAMEWORK · PLANNED", accent: "cream" },
];

export function Features() {
  return <section className="feature-section page-frame"><div className="section-intro"><div><span className="section-overline">THE STARTING POINT</span><h2>Small on purpose.<br /><em>Ready to grow.</em></h2></div><p>Truss begins with the part you can use today: a CLI that creates a real Rust backend. The framework grows from there, in the open.</p></div><div className="feature-grid">{features.map(({ icon: Icon, ...item }, index) => <Reveal key={item.index} delay={index * 0.05}><article className={`feature-card accent-${item.accent}`}><div className="feature-card-top"><span className="feature-icon"><Icon /></span><span className="feature-index">{item.index}</span></div><h3>{item.title}</h3><p>{item.text}</p><div className="feature-card-foot"><span>{item.tag}</span><i /></div></article></Reveal>)}</div></section>;
}
