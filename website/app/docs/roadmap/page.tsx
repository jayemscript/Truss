import type { Metadata } from "next";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";
import { getRoadmap } from "@/lib/content";
export const metadata: Metadata = { title: "Roadmap" };
export default function Page() {
  const releases = getRoadmap();
  return (
    <DocsArticle
      path="/docs/roadmap"
      title="Roadmap"
      description="The planned path from a starter CLI to a multi-crate Rust backend framework."
    >
      <Section title="Release overview">
        <p>
          This timeline is generated from the repository roadmap. Each release
          links to its packages. Planned features and package installation are
          marked clearly.
        </p>
        <div className="roadmap-list">
          {releases.map((r) => (
            <details
              id={r.version.replace(/[^a-z0-9]+/gi, "-")}
              key={r.version}
              className="roadmap-detail"
            >
              <summary>
                <div className="roadmap-detail-top">
                  <span className="roadmap-version">{r.version}</span>
                  <span
                    className={`release-status ${r.version === "v0.1.0" ? "release-current" : ""}`}
                  >
                    {r.status}
                    {r.status === "Planned" ? " · WIP" : ""}
                  </span>
                </div>
                <h3>{r.title}</h3>
                <p>{r.description}</p>
                <span className="details-hint">
                  View milestone details <b>↓</b>
                </span>
              </summary>
              <div className="roadmap-detail-content">
                <p className="detail-label">PACKAGES</p>
                <p className="package-list">{r.packages}</p>
                <p className="detail-label">ROADMAP ITEMS</p>
                <ul>
                  {r.features.map((f, j) => (
                    <li key={j}>
                      <span
                        className={`check-mark ${f.complete ? "is-complete" : ""}`}
                      >
                        {f.complete ? "✓" : "·"}
                      </span>
                      <span>
                        {f.text}
                        {f.complete && <small>Complete</small>}
                      </span>
                    </li>
                  ))}
                </ul>
                {r.releaseCriteria && (
                  <div className="criteria-card">
                    <p>Release criteria</p>
                    <span>{r.releaseCriteria}</span>
                  </div>
                )}
                <a
                  className="release-doc-link"
                  href={`https://github.com/jayemscript/Truss/blob/main/docs/roadmap/releases/${r.version}.md`}
                >
                  Read the {r.version} milestone ↗
                </a>
              </div>
            </details>
          ))}
        </div>
      </Section>
      <p className="source-note">
        Source:{" "}
        <a href="https://github.com/jayemscript/Truss/blob/main/docs/nestjs-inspired-rust-framework-roadmap.md">
          Truss roadmap index on GitHub ↗
        </a>
      </p>
    </DocsArticle>
  );
}
