import { readFileSync } from "node:fs";
import { join } from "node:path";
export const commands = [
  { command: "truss --help", description: "Show command help." },
  { command: "truss --version", description: "Print the installed version." },
  {
    command: "truss new <app>",
    description: "Generate a runnable Axum application.",
  },
  {
    command: "truss new <app> --run",
    description: "Generate and start an application.",
  },
];
export function getRoadmap() {
  const docsRoot = join(process.cwd(), "..", "docs");
  const source = readFileSync(join(docsRoot, "nestjs-inspired-rust-framework-roadmap.md"), "utf8");
  const rows = [
    ...source.matchAll(/^\|\s*`([^`]+)`\s*\|\s*([^|]+)\|\s*([^|]+)\|\s*([^|]+)\|$/gm),
  ];
  return rows.map((row) => {
    const version = row[1];
    const filename = `${version}.md`;
    const releasePath = join(docsRoot, "roadmap", "releases", filename);
    let section: string;
    try {
      section = readFileSync(releasePath, "utf8");
    } catch {
      return null;
    }
    const features = [...section.matchAll(/^- \[([ x])\] (.+)$/gm)].map((match) => ({ complete: match[1] === "x", text: match[2] }));
    const release = section.match(/\*\*Release when\*\* (.+)/);
    const packages = row[4].trim().replaceAll("`", "");
    const title = section.match(/^## [^—]+—\s*(.+)$/m)?.[1]?.trim() ?? row[2].trim();
    return { version, title, description: row[3].trim(), packages, status: version === "v0.1.0" ? "Available from source" : "Planned", features, releaseCriteria: release?.[1] ?? null };
  }).filter((release): release is NonNullable<typeof release> => release !== null);
}
