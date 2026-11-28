import { useState } from "react";
import { ViewIcon, ViewOffIcon } from "@hugeicons/core-free-icons";
import { HugeiconsIcon } from "@hugeicons/react";
import { usePreferencesStore } from "~/stores/preferences-store";
import { fixtureUser } from "~/lib/fixtures/domain";
import { Button } from "~/components/ui/button";
import { Input } from "~/components/ui/input";
import { Switch } from "~/components/ui/switch";
import { Textarea } from "~/components/ui/textarea";

export function SettingsPanel() {
  const remindersEnabled = usePreferencesStore((state) => state.remindersEnabled);
  const compactMode = usePreferencesStore((state) => state.compactMode);
  const setRemindersEnabled = usePreferencesStore((state) => state.setRemindersEnabled);
  const setCompactMode = usePreferencesStore((state) => state.setCompactMode);
  const apiKey = usePreferencesStore((state) => state.apiKey);
  const setApiKey = usePreferencesStore((state) => state.setApiKey);
  const [showApiKey, setShowApiKey] = useState(false);
  return <div className="mt-8 grid gap-6 lg:grid-cols-[1.3fr_1fr]"><section className="rounded-xl border border-border bg-card p-6"><h2 className="font-heading text-lg font-semibold">Your core why</h2><p className="mt-2 text-sm leading-6 text-muted-foreground">A short reminder shown when focus gets difficult.</p><label className="mt-5 block text-sm font-medium">Core why<TexareaFallback /></label></section><section className="rounded-xl border border-border bg-card p-6"><h2 className="font-heading text-lg font-semibold">Preferences</h2><div className="mt-5 space-y-5"><label className="flex items-center justify-between gap-4 text-sm"><span><span className="block font-medium">Task reminders</span><span className="mt-1 block text-muted-foreground">Keep scheduled work visible.</span></span><Switch checked={remindersEnabled} onCheckedChange={setRemindersEnabled} aria-label="Task reminders" /></label><label className="flex items-center justify-between gap-4 text-sm"><span><span className="block font-medium">Compact task list</span><span className="mt-1 block text-muted-foreground">Show more tasks at once.</span></span><Switch checked={compactMode} onCheckedChange={setCompactMode} aria-label="Compact task list" /></label></div><div className="mt-8 border-t border-border pt-5"><h3 className="font-heading text-base font-semibold">AI provider key</h3><p className="mt-1 text-sm leading-6 text-muted-foreground">Fixture-only for now. This will power task and question generation once the backend is connected.</p><label className="mt-4 block text-sm font-medium" htmlFor="api-key">API key<div className="mt-2 flex gap-2"><Input id="api-key" name="api-key" type={showApiKey ? "text" : "password"} value={apiKey} onChange={(event) => setApiKey(event.target.value)} placeholder="sk-..." autoComplete="off" className="h-11 text-base" /><Button type="button" variant="outline" size="icon" aria-label={showApiKey ? "Hide API key" : "Show API key"} onClick={() => setShowApiKey((value) => !value)}><HugeiconsIcon icon={showApiKey ? ViewOffIcon : ViewIcon} strokeWidth={1.8} aria-hidden="true" /></Button></div></label><p className="mt-2 text-xs text-muted-foreground">Stored only in this browser session. Do not use a production secret here yet.</p></div><p className="mt-6 text-xs text-muted-foreground">Signed in as {fixtureUser.email}</p></section></div>;
}

function TexareaFallback() { return <Textarea defaultValue={fixtureUser.coreWhy} name="core-why" rows={4} className="mt-2" />; }
