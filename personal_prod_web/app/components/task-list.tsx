import { CheckmarkCircle02Icon, CircleIcon } from "@hugeicons/core-free-icons";
import { HugeiconsIcon } from "@hugeicons/react";
import { Button } from "~/components/ui/button";
import { fixtureTasks } from "~/lib/fixtures/domain";

export function TaskList() {
  return (
    <section aria-labelledby="tasks-heading" className="mt-8">
      <div className="flex items-center justify-between">
        <h2 id="tasks-heading" className="font-heading text-lg font-semibold">Today&apos;s tasks</h2>
        <span className="text-sm tabular-nums text-muted-foreground">{fixtureTasks.filter((task) => task.status === "completed").length} of {fixtureTasks.length} complete</span>
      </div>
      <div className="mt-3 divide-y divide-border overflow-hidden rounded-xl border border-border bg-card">
        {fixtureTasks.map((task) => {
          const complete = task.status === "completed";
          return (
            <div key={task.title} className="flex items-center gap-3 px-4 py-4">
              <HugeiconsIcon icon={complete ? CheckmarkCircle02Icon : CircleIcon} className={complete ? "text-success" : "text-muted-foreground"} strokeWidth={1.8} aria-hidden="true" />
              <div className="min-w-0 flex-1">
                <p className={complete ? "text-sm text-muted-foreground line-through" : "text-sm font-medium"}>{task.title}</p>
                <p className="mt-1 text-xs text-muted-foreground">{task.scheduleTime} · {task.estimatedDurationMinutes} min</p>
              </div>
              <Button variant={complete ? "ghost" : "outline"} size="sm">{complete ? "Undo" : task.status === "in_progress" ? "Focus" : "Start"}</Button>
            </div>
          );
        })}
      </div>
    </section>
  );
}
