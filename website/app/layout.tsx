import type { Metadata } from "next";
import "./globals.css";
import { Footer } from "@/components/layout/footer";
import { ThemeProvider } from "@/components/theme-provider";
import { getReleaseMetadata } from "@/lib/content";

export const metadata: Metadata = {
  title: { default: "Truss · Rust backend framework", template: "%s · Truss" },
  description: "Build structured Rust backends with Truss, a NestJS-inspired framework built on Axum.",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  const { version } = getReleaseMetadata();
  return (
    <html lang="en" className="h-full antialiased" suppressHydrationWarning>
      <body className="min-h-full flex flex-col">
        <ThemeProvider>
        {children}
        <Footer version={version} />
        </ThemeProvider>
      </body>
    </html>
  );
}
