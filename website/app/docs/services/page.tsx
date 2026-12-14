import type { Metadata } from "next";
import { Code } from "@/components/code-block";
import { DocsArticle } from "@/components/docs/docs-article";
import { Section } from "@/components/docs/docs-section";

export const metadata: Metadata = { title: "Services" };

export default function Page() {
  return <DocsArticle path="/docs/services" title="Services" description="Keep dependencies explicit with normal Rust structs and constructors.">
    <Section title="Constructor wiring"><p>Services are ordinary values. Create dependencies in the application composition root and pass them into the module or controller that needs them.</p><Code language="rust" code={'struct MessageRepository;\nstruct MessageService { repository: MessageRepository }\n\nimpl MessageService {\n    fn new(repository: MessageRepository) -> Self {\n        Self { repository }\n    }\n}'} /></Section>
    <Section title="Share a service with a controller"><p>Use a module constructor to hold a service and provide handlers that use it. Keep the service&apos;s ownership visible and choose the lifetime that fits your application.</p><Code language="rust" code={'let repository = MessageRepository::new();\nlet service = MessageService::new(repository);\nlet module = MessagesModule::new(service);\n\nlet app = AppBuilder::new().module(module).build()?;'} /></Section>
    <Section title="Dependency injection roadmap"><p>v0.2.0 uses explicit constructors and registration. Provider factories, automatic dependency resolution, replacement in tests and container-managed lifetimes are planned for v0.3.0.</p><p>See the <a href="/docs/roadmap">roadmap</a> for milestone details.</p></Section>
  </DocsArticle>;
}
