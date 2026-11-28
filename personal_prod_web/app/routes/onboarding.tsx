import { useState } from "react";
import { useNavigate } from "react-router";
import { ArrowLeft01Icon, ArrowRight01Icon, CheckmarkCircle02Icon } from "@hugeicons/core-free-icons";
import { HugeiconsIcon } from "@hugeicons/react";
import { Button } from "~/components/ui/button";
import { Input } from "~/components/ui/input";
import { Textarea } from "~/components/ui/textarea";

const steps = [
	{ eyebrow: "Start with meaning", title: "What do you want to make easier?", description: "Your answer becomes a quiet reminder when the day gets noisy." },
	{ eyebrow: "Choose one direction", title: "What deserves your attention first?", description: "A small, specific goal gives your next week somewhere to land." },
	{ eyebrow: "Find your rhythm", title: "When do you think best?", description: "We will use this preference to shape your first suggested sessions." },
] as const;

export default function Onboarding() {
	const navigate = useNavigate();
	const [step, setStep] = useState(0);
	const [coreWhy, setCoreWhy] = useState("");
	const [goal, setGoal] = useState("");
	const [rhythm, setRhythm] = useState("morning");
	const isLastStep = step === steps.length - 1;
	const current = steps[step];

	function advance() {
		if (isLastStep) {
			navigate("/");
			return;
		}
		setStep((value) => value + 1);
	}

	return (
		<main id="main-content" className="min-h-dvh bg-background px-5 py-6 sm:px-8 sm:py-10">
			<div className="mx-auto flex min-h-[calc(100dvh-3rem)] max-w-3xl flex-col">
				<header className="flex items-center justify-between">
					<p className="font-heading text-lg font-semibold tracking-tight">Personal</p>
					<p className="text-sm text-muted-foreground">Step {step + 1} of {steps.length}</p>
				</header>

				<div className="mt-8 h-1 overflow-hidden rounded-full bg-muted" aria-label={`Onboarding progress: ${step + 1} of ${steps.length}`}>
					<div className="h-full rounded-full bg-primary transition-[width] duration-320 ease-standard" style={{ width: `${((step + 1) / steps.length) * 100}%` }} />
				</div>

				<section key={step} className="onboarding-step flex flex-1 flex-col justify-center py-12">
					<div className="max-w-xl">
						<p className="text-sm font-medium text-primary">{current.eyebrow}</p>
						<h1 className="mt-3 font-heading text-4xl font-semibold tracking-tight text-foreground sm:text-5xl">{current.title}</h1>
						<p className="mt-4 max-w-prose text-base leading-7 text-muted-foreground">{current.description}</p>
					</div>

					<div className="mt-10 max-w-xl">
						{step === 0 && <label className="block text-sm font-medium" htmlFor="core-why">My core why<Textarea id="core-why" value={coreWhy} onChange={(event) => setCoreWhy(event.target.value)} placeholder="I want to..." rows={5} className="mt-3" /></label>}
						{step === 1 && <label className="block text-sm font-medium" htmlFor="first-goal">My first goal<Input id="first-goal" value={goal} onChange={(event) => setGoal(event.target.value)} placeholder="For example: ship my first focused slice" className="mt-3 h-12 text-base" /></label>}
						{step === 2 && <fieldset><legend className="text-sm font-medium">My best focus window</legend><div className="mt-3 grid gap-3 sm:grid-cols-3">{[["morning", "Morning", "Quiet and clear"], ["afternoon", "Afternoon", "Steady momentum"], ["evening", "Evening", "A slower finish"]].map(([value, label, detail]) => <label key={value} className={`cursor-pointer rounded-xl border p-4 transition-[border-color,background-color,transform] duration-200 ease-standard hover:-translate-y-0.5 ${rhythm === value ? "border-primary bg-accent" : "border-border bg-card"}`}><input type="radio" name="rhythm" value={value} checked={rhythm === value} onChange={() => setRhythm(value)} className="sr-only" /><span className="block text-sm font-medium">{label}</span><span className="mt-1 block text-xs text-muted-foreground">{detail}</span>{rhythm === value && <HugeiconsIcon icon={CheckmarkCircle02Icon} className="mt-4 text-primary" strokeWidth={1.8} aria-hidden="true" />}</label>)}</div></fieldset>}
					</div>
				</section>

				<footer className="flex items-center justify-between border-t border-border pt-5">
					<Button type="button" variant="ghost" onClick={() => setStep((value) => Math.max(0, value - 1))} disabled={step === 0}><HugeiconsIcon icon={ArrowLeft01Icon} data-icon="inline-start" aria-hidden="true" />Back</Button>
					<Button type="button" onClick={advance}>{isLastStep ? "Enter my workspace" : "Continue"}<HugeiconsIcon icon={ArrowRight01Icon} data-icon="inline-end" aria-hidden="true" /></Button>
				</footer>
			</div>
		</main>
	);
}
