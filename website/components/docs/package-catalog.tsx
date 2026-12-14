import { getPackageCatalog, getReleaseMetadata } from "@/lib/content";

export function PackageCatalog() {
  const packages = getPackageCatalog();
  const { publication } = getReleaseMetadata();
  return <div className="command-table"><table><thead><tr><th>Package</th><th>Version</th><th>Purpose</th><th>Availability</th></tr></thead><tbody>{packages.map((item) => { const published = publication.publishedPackages.includes(item.name); return <tr key={item.name}><td><code>{item.name}</code></td><td>{item.version}</td><td>{item.description}</td><td>{published ? "Published" : publication.status}</td></tr>; })}</tbody></table></div>;
}
