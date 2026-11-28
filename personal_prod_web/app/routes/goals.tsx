import { useState } from "react";
import { SparklesIcon } from "@hugeicons/core-free-icons";
import { HugeiconsIcon } from "@hugeicons/react";
import { PageHeader } from "~/components/page-header";
import { Button } from "~/components/ui/button";
import { FixtureTaskCount, GoalWorkspace, ExistingGoalSummary } from "~/components/goal-workspace";
import { AchievementChart } from "~/components/achievement-chart";
import { fixtureGoals, fixtureTasks } from "~/lib/fixtures/domain";
import { getGoalAchievement } from "~/lib/scoring";

export default function Goals() {
	const [isGoalDialogOpen, setIsGoalDialogOpen] = useState(false);

	return <>
		<PageHeader title="Goals" description="Give Personal the context, time, and coaching style it needs to shape useful daily work." action={<Button type="button" onClick={() => setIsGoalDialogOpen(true)}><HugeiconsIcon icon={SparklesIcon} data-icon="inline-start" aria-hidden="true" />Add a goal</Button>} />
		<div className="mt-6"><FixtureTaskCount /></div>
		<section className="mt-8">
			<div className="flex items-end justify-between gap-4"><div><h2 className="font-heading text-lg font-semibold">Current goals</h2><p className="mt-1 text-sm text-muted-foreground">Your generated plans stay connected to the reasons behind them.</p></div></div>
			<ExistingGoalSummary />
		</section>
		<div className="mt-12 border-t border-border pt-8">
			<GoalWorkspace dialogOpen={isGoalDialogOpen} onDialogOpenChange={setIsGoalDialogOpen} />
		</div>
		<div className="mt-12 border-t border-border pt-8">
			<AchievementChart data={fixtureGoals.map((goal) => ({ name: goal.name, achievement: getGoalAchievement(goal, fixtureTasks), grade: "" }))} />
		</div>
	</>;
}
