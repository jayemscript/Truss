import { Header } from "@/components/layout/header";
import { DocsSidebar } from "@/components/layout/docs-sidebar";
import { getReleaseMetadata } from "@/lib/content";

export default function DocsLayout({ children }: LayoutProps<"/docs">) {
  const { version } = getReleaseMetadata();
  return <><Header version={version} /><main className="docs-frame page-frame"><DocsSidebar version={version} />{children}</main></>;
}
