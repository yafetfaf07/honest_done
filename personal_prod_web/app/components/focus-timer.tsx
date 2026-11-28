import { useEffect, useState } from "react";
import { Button } from "~/components/ui/button";

const FOCUS_SECONDS = 25 * 60;

export function FocusTimer() {
  const [remaining, setRemaining] = useState(FOCUS_SECONDS);
  const [running, setRunning] = useState(false);

  useEffect(() => {
    if (!running) return;
    const interval = window.setInterval(() => setRemaining((value) => value > 0 ? value - 1 : 0), 1000);
    return () => window.clearInterval(interval);
  }, [running]);

  const minutes = Math.floor(remaining / 60).toString().padStart(2, "0");
  const seconds = (remaining % 60).toString().padStart(2, "0");

  return (
    <section aria-labelledby="timer-heading" className="rounded-xl border border-border bg-card p-6 text-center">
      <p className="text-sm font-medium text-primary">One clear stretch</p>
      <h2 id="timer-heading" className="sr-only">Focus timer</h2>
      <p aria-live="polite" className="mt-5 font-heading text-6xl font-semibold tabular-nums tracking-tight">{minutes}:{seconds}</p>
      <p className="mx-auto mt-3 max-w-sm text-sm leading-6 text-muted-foreground">Review the contract, then stop when the timer stops. The goal is attention, not endurance.</p>
      <div className="mt-6 flex justify-center gap-3"><Button onClick={() => setRunning((value) => !value)}>{running ? "Pause" : "Start focus"}</Button><Button variant="outline" onClick={() => { setRunning(false); setRemaining(FOCUS_SECONDS); }}>Reset</Button></div>
    </section>
  );
}
