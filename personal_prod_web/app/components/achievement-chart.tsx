import { Bar, BarChart, CartesianGrid, XAxis, YAxis } from "recharts";
import { ChartContainer, ChartTooltip, ChartTooltipContent, type ChartConfig } from "~/components/ui/chart";

type AchievementDatum = { name: string; achievement: number; grade: string };

const chartConfig = {
  achievement: { label: "Achievement", color: "var(--color-primary)" },
} satisfies ChartConfig;

export function AchievementChart({ data, title = "Goal achievement" }: { data: AchievementDatum[]; title?: string }) {
  return (
    <section aria-labelledby="achievement-chart-title" className="rounded-xl border border-border bg-card p-6">
      <div className="flex items-start justify-between gap-4">
        <div><h2 id="achievement-chart-title" className="font-heading text-lg font-semibold">{title}</h2><p className="mt-1 text-sm text-muted-foreground">Calculated from task completion and verification.</p></div>
        <span className="text-xs text-muted-foreground">0-100 points</span>
      </div>
      <ChartContainer config={chartConfig} className="mt-6 min-h-[220px] w-full">
        <BarChart accessibilityLayer data={data} margin={{ top: 8, right: 8, left: -18, bottom: 8 }}>
          <CartesianGrid vertical={false} stroke="var(--border)" />
          <XAxis dataKey="name" tickLine={false} axisLine={false} tickMargin={8} />
          <YAxis domain={[0, 100]} tickLine={false} axisLine={false} tickMargin={8} tickFormatter={(value) => `${value}`} />
          <ChartTooltip content={<ChartTooltipContent formatter={(value, _name, item) => <div className="flex min-w-32 justify-between gap-4"><span>{item.payload?.grade} grade</span><strong>{value}/100</strong></div>} />} />
          <Bar dataKey="achievement" fill="var(--color-achievement)" radius={6} maxBarSize={64} />
        </BarChart>
      </ChartContainer>
      <div className="mt-2 flex justify-between text-xs text-muted-foreground"><span>Needs attention</span><span>Strong progress</span></div>
    </section>
  );
}

export function TaskScoreChart({ data }: { data: AchievementDatum[] }) {
  return <AchievementChart data={data} title="Task scores" />;
}