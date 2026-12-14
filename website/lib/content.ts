import "server-only";
import { readFileSync } from "node:fs";
import { join } from "node:path";

// Keep source paths explicit so Next can trace only the repository data used here.
const repositoryFiles: Record<string, string> = {
  "Cargo.toml": readFileSync(join(process.cwd(), "..", "Cargo.toml"), "utf8"),
  "CHANGELOG.md": readFileSync(join(process.cwd(), "..", "CHANGELOG.md"), "utf8"),
  "docs/nestjs-inspired-rust-framework-roadmap.md": readFileSync(join(process.cwd(), "..", "docs", "nestjs-inspired-rust-framework-roadmap.md"), "utf8"),
  "docs/roadmap/releases/v0.1.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.1.0.md"), "utf8"),
  "docs/roadmap/releases/v0.2.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.2.0.md"), "utf8"),
  "docs/roadmap/releases/v0.3.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.3.0.md"), "utf8"),
  "docs/roadmap/releases/v0.4.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.4.0.md"), "utf8"),
  "docs/roadmap/releases/v0.5.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.5.0.md"), "utf8"),
  "docs/roadmap/releases/v0.6.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.6.0.md"), "utf8"),
  "docs/roadmap/releases/v0.7.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.7.0.md"), "utf8"),
  "docs/roadmap/releases/v0.8.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.8.0.md"), "utf8"),
  "docs/roadmap/releases/v0.9.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v0.9.0.md"), "utf8"),
  "docs/roadmap/releases/v1.0.0-rc.1.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v1.0.0-rc.1.md"), "utf8"),
  "docs/roadmap/releases/v1.0.0.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v1.0.0.md"), "utf8"),
  "docs/roadmap/releases/v1.x.md": readFileSync(join(process.cwd(), "..", "docs", "roadmap", "releases", "v1.x.md"), "utf8"),
  "crates/truss-rs-core/Cargo.toml": readFileSync(join(process.cwd(), "..", "crates", "truss-rs-core", "Cargo.toml"), "utf8"),
  "crates/truss-rs-axum/Cargo.toml": readFileSync(join(process.cwd(), "..", "crates", "truss-rs-axum", "Cargo.toml"), "utf8"),
  "crates/truss-rs/Cargo.toml": readFileSync(join(process.cwd(), "..", "crates", "truss-rs", "Cargo.toml"), "utf8"),
};

export const commands = [
  { command: "truss-rs --help", description: "Show command help." },
  { command: "truss-rs --version", description: "Print the installed version." },
  { command: "truss-rs new <app>", description: "Generate a modular Truss application." },
  { command: "truss-rs new <app> --run", description: "Generate and start an application." },
  { command: "truss-rs new <app> --standalone", description: "Generate the standalone Axum starter." },
  { command: "truss-rs generate module <name>", description: "Generate and register a feature module." },
  { command: "truss-rs g module <name>", description: "Short alias for module generation." },
];

function readRepositoryFile(path: string) {
  const content = repositoryFiles[path];
  if (!content) throw new Error(`Required repository content is not configured: ${path}.`);
  return content;
}

function sectionText(manifest: string, section: string) {
  const lines = manifest.split(/\r?\n/);
  const start = lines.findIndex((line) => line.trim() === `[${section}]`);
  if (start < 0) return "";
  const end = lines.findIndex((line, index) => index > start && /^\s*\[/.test(line));
  return lines.slice(start + 1, end < 0 ? undefined : end).join("\n");
}

function manifestField(manifest: string, field: string) {
  const packageSection = sectionText(manifest, "package");
  const declaration = packageSection.match(new RegExp(`^${field}(?:\\.workspace)?\\s*=\\s*(?:"([^"]*)"|(true))`, "m"));
  if (declaration?.[1]) return declaration[1];
  if (field === "version" && declaration?.[2]) {
    const workspaceVersion = sectionText(readRepositoryFile("Cargo.toml"), "workspace.package")
      .match(/^version\s*=\s*"([^"]+)"/m)?.[1];
    if (workspaceVersion) return workspaceVersion;
  }
  throw new Error(`Missing ${field} in a Cargo package manifest.`);
}

export function getReleaseMetadata() {
  const manifest = readRepositoryFile("Cargo.toml");
  const publication = JSON.parse(readFileSync(join(process.cwd(), "publication-status.json"), "utf8")) as {
    version: string;
    status: string;
    publishedPackages: string[];
  };
  const version = manifestField(manifest, "version");
  if (publication.version !== version) {
    throw new Error("The website publication status version must match Cargo.toml.");
  }
  return { version, publication };
}

export function getPackageCatalog() {
  const manifests = [
    "Cargo.toml",
    "crates/truss-rs-core/Cargo.toml",
    "crates/truss-rs-axum/Cargo.toml",
    "crates/truss-rs/Cargo.toml",
  ];
  return manifests.map((path) => {
    const manifest = readRepositoryFile(path);
    return {
      name: manifestField(manifest, "name"),
      version: manifestField(manifest, "version"),
      description: manifestField(manifest, "description"),
    };
  });
}

export function getChangelog() {
  return readRepositoryFile("CHANGELOG.md");
}

export function getCurrentReleaseNotes() {
  const { version } = getReleaseMetadata();
  const changelog = getChangelog();
  const start = changelog.indexOf(`## [${version}]`);
  if (start < 0) return { version, date: null, highlights: [] as string[] };
  const remaining = changelog.slice(start);
  const nextHeading = remaining.slice(1).search(/^## /m);
  const entry = nextHeading < 0 ? remaining : remaining.slice(0, nextHeading + 1);
  const heading = entry.match(/^## \[[^\]]+\](?:\s*-\s*(.+))?$/m);
  const highlights = [...entry.matchAll(/^- (.+)$/gm)].map((match) => match[1]);
  return { version, date: heading?.[1] ?? null, highlights };
}

export function getRoadmap() {
  const source = readRepositoryFile("docs/nestjs-inspired-rust-framework-roadmap.md");
  const rows = [
    ...source.matchAll(/^\|\s*`([^`]+)`\s*\|\s*([^|]+)\|\s*([^|]+)\|\s*([^|]+)\|$/gm),
  ];
  const { publication } = getReleaseMetadata();
  return rows.map((row) => {
    const version = row[1];
    const releasePath = `docs/roadmap/releases/${version}.md`;
    let section: string;
    try {
      section = readRepositoryFile(releasePath);
    } catch (error) {
      throw new Error(`Roadmap milestone ${version} is missing at ${releasePath}.`, { cause: error });
    }
    const features = [...section.matchAll(/^- \[([ x])\] (.+)$/gm)].map((match) => ({ complete: match[1] === "x", text: match[2] }));
    const release = section.match(/\*\*Release when\*\* (.+)/);
    const packages = row[4].trim().replaceAll("`", "");
    const title = section.match(/^## [^—]+—\s*(.+)$/m)?.[1]?.trim() ?? row[2].trim();
    const isCurrent = version === `v${publication.version}`;
    const status = isCurrent ? publication.status : version === "v0.1.0" ? "Available from source" : "Planned";
    return { version, title, description: row[3].trim(), packages, status, isCurrent, features, releaseCriteria: release?.[1] ?? null };
  });
}
