import type { Metadata } from "next";
import NotFound from "@/components/NotFound/NotFound";
import Shell from "@/components/Shell/Shell";
import { loadContent } from "@/lib/api";

export const metadata: Metadata = {
  title: "Страница не найдена",
  robots: { index: false, follow: true },
};

// Any unknown address, and notFound() from a page. The root not-found sits outside the (site)
// group, so it brings the site's shell itself.
export default async function NotFoundPage() {
  const { profile, categories } = await loadContent();
  return (
    <Shell profile={profile} categories={categories}>
      <NotFound />
    </Shell>
  );
}
