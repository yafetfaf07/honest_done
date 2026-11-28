import type { Route } from "./+types/home";
import { PageHeader } from "~/components/page-header";
import { TaskList } from "~/components/task-list";

export function meta({}: Route.MetaArgs) {
  return [
    { title: "Today | Personal" },
    { name: "description", content: "A calm view of the work that matters today." },
  ];
}

export default function Home() {
  return (
    <>
      <PageHeader title="Good morning, Alex" description="Three meaningful steps are waiting. Keep the day small enough to begin." />
      <div className="mt-8 grid gap-4 sm:grid-cols-3">
        {[["2", "day streak"], ["420", "XP earned"], ["68%", "week progress"]].map(([value, label]) => (
          <div key={label} className="rounded-xl border border-border bg-card p-5">
            <p className="font-heading text-2xl font-semibold tabular-nums">{value}</p>
            <p className="mt-1 text-sm text-muted-foreground">{label}</p>
          </div>
        ))}
      </div>
      <TaskList />
    </>
  );
}
