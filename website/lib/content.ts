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
  const source = readFileSync(
    join(
      process.cwd(),
      "..",
      "docs",
      "nestjs-inspired-rust-framework-roadmap.md",
    ),
    "utf8",
  );
  const rows = [
    ...source.matchAll(/^\|\s*`([^`]+)`\s*\|\s*([^|]+)\|\s*([^|]+)\|$/gm),
  ];
  return rows.map((row) => {
    const version = row[1];
    const headingStart = source.indexOf(`## ${version} —`);
    if (headingStart < 0) return null;
    const nextHeading = source.indexOf("\n## ", headingStart + 1);
    const section = source.slice(headingStart, nextHeading < 0 ? undefined : nextHeading);
    const features = [...section.matchAll(/^- \[([ x])\] (.+)$/gm)].map((match) => ({ complete: match[1] === "x", text: match[2] }));
    const release = section.match(/\*\*Release when\*\* (.+)/);
    return { version, title: row[2].trim(), description: row[3].trim(), status: version === "v0.1.0" ? "Available from source" : "Planned", features, releaseCriteria: release?.[1] ?? null };
  }).filter((release): release is NonNullable<typeof release> => release !== null);
}
