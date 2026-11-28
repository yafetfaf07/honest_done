import type { ReactNode } from "react";
import { AppSidebar } from "~/components/app-sidebar";
import { MobileNav } from "~/components/mobile-nav";

export function AppShell({ children }: { children: ReactNode }) {
  return (
    <div className="min-h-dvh bg-background">
      <AppSidebar />
      <div className="min-h-dvh lg:pl-64">
        <main id="main-content" className="mx-auto w-full max-w-7xl px-4 pb-24 pt-6 sm:px-6 lg:px-10 lg:pb-10">
          {children}
        </main>
        <MobileNav />
      </div>
    </div>
  );
}