import { NavLink } from "react-router";
import { Calendar01Icon, ChartBarLineIcon, Settings01Icon, Target02Icon, Timer02Icon } from "@hugeicons/core-free-icons";
import { HugeiconsIcon } from "@hugeicons/react";
import { ThemeToggle } from "~/components/theme-toggle";

const navigation = [
  { to: "/", label: "Today", icon: Calendar01Icon, end: true },
  { to: "/plan", label: "Plan", icon: Calendar01Icon },
  { to: "/goals", label: "Goals", icon: Target02Icon },
  { to: "/focus", label: "Focus", icon: Timer02Icon },
  { to: "/progress", label: "Progress", icon: ChartBarLineIcon },
  { to: "/settings", label: "Settings", icon: Settings01Icon },
];

export function AppSidebar() {
  return (
    <aside className="fixed inset-y-0 left-0 z-30 hidden w-64 flex-col border-r border-border bg-card px-4 py-6 lg:flex">
      <div className="px-3">
        <p className="font-heading text-lg font-semibold tracking-tight">Personal</p>
        <p className="mt-1 text-xs text-muted-foreground">Make today count.</p>
      </div>
      <nav aria-label="Primary navigation" className="mt-10 flex flex-1 flex-col gap-1">
        {navigation.map((item) => (
          <NavLink
            key={item.to}
            to={item.to}
            end={item.end}
            className={({ isActive }) => `flex min-h-10 items-center gap-3 rounded-lg px-3 text-sm font-medium transition-colors ${isActive ? "bg-accent text-accent-foreground" : "text-muted-foreground hover:bg-muted hover:text-foreground"}`}
          >
            <HugeiconsIcon icon={item.icon} strokeWidth={1.8} aria-hidden="true" />
            {item.label}
          </NavLink>
        ))}
      </nav>
      <div className="flex items-center justify-between border-t border-border px-3 pt-4">
        <span className="text-xs text-muted-foreground">Appearance</span>
        <ThemeToggle />
      </div>
    </aside>
  );
}