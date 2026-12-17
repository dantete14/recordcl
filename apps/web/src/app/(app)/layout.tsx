import { TopBar } from "@/components/shell/top-bar";
import { BottomNav } from "@/components/shell/bottom-nav";

export default function AppLayout({ children }: LayoutProps<"/">) {
  return (
    <>
      <TopBar />
      <main className="mx-auto w-full max-w-5xl px-4 pb-28 pt-4 md:pb-12">{children}</main>
      <BottomNav />
    </>
  );
}
