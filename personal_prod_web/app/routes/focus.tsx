import { PlaceholderPage } from "./page";
import { PageHeader } from "~/components/page-header";
import { FocusTimer } from "~/components/focus-timer";

export default function Focus() { return <><PageHeader title="Focus" description="Give one important task your full attention for a bounded stretch." /><div className="mt-8 grid gap-6 lg:grid-cols-[1.2fr_0.8fr]"><FocusTimer /><aside className="rounded-xl border border-border bg-card p-6"><p className="text-sm font-medium text-primary">Your core why</p><p className="mt-3 text-lg leading-8">I want to make thoughtful work easier to return to.</p><p className="mt-5 text-sm leading-6 text-muted-foreground">When you leave this tab, the session keeps a quiet record. A longer absence will bring a gentle nudge when you return.</p></aside></div></>; }
