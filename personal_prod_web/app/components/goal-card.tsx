import { ArrowUpRight01Icon } from "@hugeicons/core-free-icons";
import { HugeiconsIcon } from "@hugeicons/react";
import { Link } from "react-router";
import { fixtureGoals } from "~/lib/fixtures/domain";

export function GoalCard({ goalId }: { goalId: string }) {
  const goal = fixtureGoals.find((item) => item.id === goalId) ?? fixtureGoals[0];
  return (
    <article className="rounded-xl border border-border bg-card p-5">
      <div className="flex items-start justify-between gap-4">
        <div><p className="text-xs font-medium text-primary">{goal.category}</p><h2 className="mt-2 font-heading text-lg font-semibold">{goal.name}</h2></div>
        <Link to={`/goals/${goal.id}`} aria-label={`Open ${goal.name}`} className="rounded-lg p-2 text-muted-foreground hover:bg-muted hover:text-foreground"><HugeiconsIcon icon={ArrowUpRight01Icon} strokeWidth={1.8} aria-hidden="true" /></Link>
      </div>
      <p className="mt-3 text-sm leading-6 text-muted-foreground">{goal.description}</p>
      <div className="mt-5"><div className="flex justify-between text-xs"><span className="text-muted-foreground">Progress</span><span className="tabular-nums text-foreground">{goal.progress}%</span></div><div className="mt-2 h-2 overflow-hidden rounded-full bg-muted"><div className="h-full rounded-full bg-primary" style={{ width: `${goal.progress}%` }} /></div></div>
    </article>
  );
}
