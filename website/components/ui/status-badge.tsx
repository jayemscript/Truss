export function StatusBadge({ children, tone = "planned" }: { children: React.ReactNode; tone?: "available" | "planned" }) {
  return <span className={`status-badge status-${tone}`}><span className="status-dot" aria-hidden="true" />{children}</span>;
}
