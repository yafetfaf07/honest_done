import { PlaceholderPage } from "./page";
import { PageHeader } from "~/components/page-header";
import { GoalCard } from "~/components/goal-card";
import { fixtureTasks } from "~/lib/fixtures/domain";

export default function GoalDetail() { return <><PageHeader title="Build Personal" description="A focused view of progress, tasks, and the next useful action." /><div className="mt-8 grid gap-6 lg:grid-cols-[0.8fr_1.2fr]"><GoalCard goalId="goal-product" /><section className="rounded-xl border border-border bg-card p-6"><h2 className="font-heading text-lg font-semibold">Tasks in this goal</h2><div className="mt-4 space-y-3">{fixtureTasks.map((task) => <div key={task.id} className="flex items-center justify-between gap-4 border-b border-border pb-3 last:border-0 last:pb-0"><span className="text-sm">{task.title}</span><span className="text-xs capitalize text-muted-foreground">{task.status.replace("_", " ")}</span></div>)}</div></section></div></>; }
