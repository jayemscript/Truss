import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";

export const metadata: Metadata = { title: "Controllers" };

export default function Page() {
  return <DocsArticle path="/docs/controllers" title="Controllers" description="Group Axum handlers under feature routes and keep route metadata aligned with router construction.">
    <Section title="Declare routes"><p>A controller groups handlers and associates each route with a method and path. Truss validates declared routes before it composes the final Axum router.</p><p>Use the controller builder exported by <code>truss-rs-axum</code> or the facade prelude. The method-specific route helpers keep declarations explicit and typed.</p></Section>
    <Section title="Route prefixes"><p>Give controllers a prefix for a feature and declare relative paths below it. The resulting full path is used for route registration and duplicate checks.</p><Code language="text" code={'Controller prefix: /messages\nRoute:          /{id}\nResult:         /messages/{id}'} /></Section>
    <Section title="Axum handlers and extractors"><p>Handlers remain Axum handlers. Continue using Axum&apos;s path, query, header and JSON extractors, return Axum responses, and layer middleware with Tower.</p><Code language="rust" code={'async fn show(\n    axum::extract::Path(id): axum::extract::Path<String>,\n) -> String {\n    format!("message {id}")\n}'} /></Section>
    <Section title="Compose routers"><p>Framework routes compose with directly mounted Axum routes. Apply Tower layers with Axum&apos;s router APIs, then register the router with the application builder.</p><Code language="rust" code={'let router = Router::new()\n    .route("/ready", axum::routing::get(ready))\n    .layer(my_tower_layer);\n\nlet app = AppBuilder::new()\n    .module(HealthModule)\n    .router(router)\n    .build()?;'} /></Section>
    <Section title="Route conflicts"><p>Truss reports duplicate declared module routes with their method, path and module names during application construction. An opaque third-party Axum router cannot be fully inspected before Axum merges it, so direct-router conflicts surface as composition errors.</p></Section>
  </DocsArticle>;
}
