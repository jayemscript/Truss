import Link from "next/link";
import { FiArrowUpRight, FiCheck } from "react-icons/fi";
import { Code } from "@/components/code-block";
import { Reveal } from "@/components/motion/reveal";
import { getReleaseMetadata } from "@/lib/content";

export async function QuickStart() {
  const { publication } = getReleaseMetadata();
  const install = publication.status === "Published" ? "cargo install truss-rs-cli --locked" : "cargo install --path . --locked";
  return <section className="quickstart-section page-frame"><Reveal className="quickstart-aside"><span className="section-overline">01 / GET MOVING</span><h2>Your first<br />health check.</h2><p>Install the CLI, create a new project, and your generated service is ready to answer.</p><Link href="/docs/getting-started">Read the full guide <FiArrowUpRight /></Link><ul><li><FiCheck /> Rust &amp; Cargo</li><li><FiCheck /> No account required</li><li><FiCheck /> Local development</li></ul></Reveal><Reveal className="quickstart-code" delay={0.08}><div className="code-card-heading"><div><span className="terminal-glyph">›_</span><div><strong>From zero to running</strong><small>macOS · Linux · Windows</small></div></div><span className="available-chip"><i /> 4 STEPS</span></div><Code language="bash" code={`${install}\ntruss-rs new my-api\ncd my-api\ncargo run`} /><div className="quickstart-result"><span className="result-mark"><FiCheck /></span><span><strong>Server is listening</strong><small>GET http://127.0.0.1:3000/health</small></span><span className="result-code">200 OK</span></div></Reveal></section>;
}
