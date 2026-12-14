import { Header } from "@/components/layout/header";
import { Hero } from "@/components/landing/hero";
import { Features } from "@/components/landing/features";
import { QuickStart } from "@/components/landing/quick-start";
import { RoadmapPreview } from "@/components/landing/roadmap-preview";

export default function Home() {
  return (
    <>
      <Header />
      <main className="flex-1"><Hero /><Features /><QuickStart /><RoadmapPreview /></main>
    </>
  );
}
