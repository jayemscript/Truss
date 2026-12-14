import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";

export const metadata: Metadata = { title: "Modules" };

export default function Page() {
  return <DocsArticle path="/docs/modules" title="Modules" description="Group application features and declare their dependencies with ordinary Rust types.">
    <Section title="Declare a module"><p>A module provides metadata that identifies the feature and its imports. The core graph remains independent of HTTP types.</p><Code language="rust" code={'use truss::prelude::*;\n\nstruct MessagesModule;\n\nimpl Module for MessagesModule {\n    fn metadata(&self) -> ModuleMetadata {\n        ModuleMetadata::new("messages").import("health")\n    }\n}'} /></Section>
    <Section title="Imports and exports"><p>Imports name the modules that provide a feature&apos;s dependencies. Typed exports describe services an importing module can receive through its constructor. The graph checks that imported modules are registered and that declared exports are valid.</p><p>Provider factories and automatic resolution are planned for the dependency injection milestone.</p></Section>
    <Section title="Register modules"><p>HTTP feature modules implement the HTTP module contract and are registered explicitly at the application composition root. Validation happens before the router is built or the listener starts.</p><Code language="rust" code={'let app = AppBuilder::new()\n    .module(HealthModule)\n    .module(MessagesModule)\n    .build()?;'} /></Section>
    <Section title="Generate a feature module"><p>In a generated modular application, use the CLI generator to create the module, controller and service, then update its generated registration section.</p><Code code={'truss-rs generate module messages'} /><p>The generator reports unsupported application layouts and duplicate modules. It preserves user-written code outside its generated sections.</p></Section>
    <Section title="Validation"><p>Startup validation reports duplicate module names, missing imports, invalid exports and circular imports with the relevant module or dependency chain. Resolve the reported registration issue before starting the service.</p></Section>
  </DocsArticle>;
}
