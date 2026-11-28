import { Outlet } from "react-router";
import { AppShell } from "~/components/app-shell";
import { SessionGate } from "~/components/session-gate";

export default function AppLayout() {
  return (
    <SessionGate>
      <AppShell>
        <Outlet />
      </AppShell>
    </SessionGate>
  );
}