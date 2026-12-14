import { FiBox, FiLayers, FiZap } from "react-icons/fi";
import { Reveal } from "@/components/motion/reveal";

const features = [
  { icon: FiZap, index: "01", title: "Start with a command", text: "Generate a modular backend or choose the standalone Axum starter.", tag: "CLI · SOURCE INSTALL", accent: "peach" },
  { icon: FiLayers, index: "02", title: "Stand on Axum", text: "Keep native handlers, extractors, routers and Tower middleware in your application.", tag: "HTTP · AXUM ADAPTER", accent: "blue" },
  { icon: FiBox, index: "03", title: "Organize by feature", text: "Register modules, compose controllers and connect services through constructors.", tag: "FRAMEWORK · V0.2.0", accent: "cream" },
];

export function Features() {
  return <section className="feature-section page-frame"><div className="section-intro"><div><span className="section-overline">THE FRAMEWORK</span><h2>Small on purpose.<br /><em>Ready to grow.</em></h2></div><p>Truss gives Rust backends a clear module structure while keeping the underlying Axum ecosystem open to direct use.</p></div><div className="feature-grid">{features.map(({ icon: Icon, ...item }, index) => <Reveal key={item.index} delay={index * 0.05}><article className={`feature-card accent-${item.accent}`}><div className="feature-card-top"><span className="feature-icon"><Icon /></span><span className="feature-index">{item.index}</span></div><h3>{item.title}</h3><p>{item.text}</p><div className="feature-card-foot"><span>{item.tag}</span><i /></div></article></Reveal>)}</div></section>;
}
