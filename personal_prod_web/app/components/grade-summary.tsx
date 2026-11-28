import { getLetterGrade } from "~/lib/scoring";

export function GradeSummary({ score, label = "Overall task grade" }: { score: number; label?: string }) {
  const grade = getLetterGrade(score);
  return <div className="flex items-center gap-4 rounded-xl border border-border bg-card p-5"><div className="flex size-14 items-center justify-center rounded-xl bg-accent font-heading text-3xl font-semibold text-accent-foreground">{grade}</div><div><p className="text-sm font-medium">{label}</p><p className="mt-1 text-2xl font-semibold tabular-nums">{score}<span className="text-base font-normal text-muted-foreground">/100</span></p><p className="mt-1 text-xs text-muted-foreground">A 90+ · B 80-89 · C 70-79 · D 60-69 · F below 60</p></div></div>;
}