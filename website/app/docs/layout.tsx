import { Header } from "@/components/layout/header";
import { DocsSidebar } from "@/components/layout/docs-sidebar";

export default function DocsLayout({ children }: LayoutProps<"/docs">) {
  return <><Header /><main className="docs-frame page-frame"><DocsSidebar />{children}</main></>;
}
