import { NavLink } from "react-router";

const navigation = [
  ["/", "Today"],
  ["/plan", "Plan"],
  ["/goals", "Goals"],
  ["/focus", "Focus"],
  ["/settings", "Settings"],
] as const;

export function MobileNav() {
  return (
    <nav aria-label="Mobile navigation" className="fixed inset-x-0 bottom-0 z-30 border-t border-border bg-card/95 px-2 py-2 backdrop-blur lg:hidden">
      <div className="mx-auto grid max-w-lg grid-cols-5 gap-1">
        {navigation.map(([to, label]) => (
          <NavLink key={to} to={to} end={to === "/"} className={({ isActive }) => `flex min-h-11 flex-col items-center justify-center rounded-lg text-xs ${isActive ? "bg-accent font-medium text-accent-foreground" : "text-muted-foreground"}`}>
            {label}
          </NavLink>
        ))}
      </div>
    </nav>
  );
}