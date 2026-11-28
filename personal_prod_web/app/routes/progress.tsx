import { PageHeader } from "~/components/page-header";
import { ProgressHeatmap } from "~/components/progress-heatmap";
import { AchievementChart, TaskScoreChart } from "~/components/achievement-chart";
import { GradeSummary } from "~/components/grade-summary";
import { fixtureGoals, fixtureTasks } from "~/lib/fixtures/domain";
import { getAverageTaskScore, getGoalAchievement, scoreTasks } from "~/lib/scoring";

export default function Progress() {
	const scoredTasks = scoreTasks(fixtureTasks);
	const averageScore = getAverageTaskScore(fixtureTasks);
	const goalData = fixtureGoals.map((goal) => ({ name: goal.name, achievement: getGoalAchievement(goal, fixtureTasks), grade: "" }));
	const taskData = scoredTasks.map((task) => ({ name: task.title.replace(/^\w+\s+/, "").slice(0, 18), achievement: task.score, grade: task.grade }));

	return <>
		<PageHeader title="Progress" description="See the pattern of your consistency, not just a single day's result." />
		<div className="mt-8 grid gap-4 md:grid-cols-[minmax(0,1fr)_minmax(0,0.8fr)]"><GradeSummary score={averageScore} /><div className="rounded-xl border border-border bg-card p-5"><p className="text-sm font-medium">Scoring model</p><p className="mt-2 text-sm leading-6 text-muted-foreground">Completed tasks earn 85 points before verification. In-progress tasks earn 50, upcoming tasks earn 0, and verification can refine the result.</p></div></div>
		<div className="mt-6 grid gap-6 xl:grid-cols-2"><AchievementChart data={goalData} /><TaskScoreChart data={taskData} /></div>
		<div className="mt-6 grid gap-6 lg:grid-cols-[1.3fr_0.7fr]"><section className="rounded-xl border border-border bg-card p-6"><div className="flex items-start justify-between"><div><h2 className="font-heading text-lg font-semibold">Practice over time</h2><p className="mt-1 text-sm text-muted-foreground">The last 12 weeks</p></div><span className="text-2xl font-semibold tabular-nums">{averageScore}%</span></div><div className="mt-8 overflow-x-auto pb-2"><ProgressHeatmap /></div><div className="mt-4 flex justify-between text-xs text-muted-foreground"><span>Less</span><span>More</span></div></section><section className="rounded-xl border border-border bg-card p-6"><h2 className="font-heading text-lg font-semibold">This week</h2><dl className="mt-5 space-y-4">{[["Tasks scored", String(scoredTasks.length)], ["Focus minutes", "214"], ["Current streak", "2 days"]].map(([label, value]) => <div key={label} className="flex items-baseline justify-between gap-4"><dt className="text-sm text-muted-foreground">{label}</dt><dd className="font-heading text-xl font-semibold tabular-nums">{value}</dd></div>)}</dl></section></div>
	</>;
}
