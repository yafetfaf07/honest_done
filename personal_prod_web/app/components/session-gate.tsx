import type { ReactNode } from "react";
import { Link } from "react-router";
import { useSessionStore } from "~/stores/session-store";

export function SessionGate({ children }: { children: ReactNode }) {
  const user = useSessionStore((state) => state.user);

  if (!user) {
    return (
      <main id="main-content" className="mx-auto flex min-h-dvh max-w-md flex-col justify-center px-6">
        <h1 className="font-heading text-3xl font-semibold">Sign in to continue</h1>
        <p className="mt-2 text-sm leading-6 text-muted-foreground">Your goals and focus history stay attached to your private workspace.</p>
        <Link className="mt-6 inline-flex h-10 items-center justify-center rounded-lg bg-primary px-4 text-sm font-medium text-primary-foreground" to="/login">Go to sign in</Link>
      </main>
    );
  }

  return <>{children}</>;
}
