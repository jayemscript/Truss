import { Header } from "@/components/layout/header";
import { Hero } from "@/components/landing/hero";
import { Features } from "@/components/landing/features";
import { QuickStart } from "@/components/landing/quick-start";
import { RoadmapPreview } from "@/components/landing/roadmap-preview";
import { getReleaseMetadata } from "@/lib/content";
import { PackageCards } from "@/components/landing/package-cards";

export default function Home() {
  const { version, publication } = getReleaseMetadata();
  return (
    <>
      <Header version={version} />
      <main className="flex-1"><Hero version={version} publicationStatus={publication.status} /><Features /><PackageCards /><QuickStart /><RoadmapPreview /></main>
    </>
  );
}
