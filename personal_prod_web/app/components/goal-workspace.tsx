import { useState } from "react";
import {
  ArrowRight01Icon,
  CheckmarkCircle02Icon,
  CircleIcon,
  FileUploadIcon,
  Link01Icon,
  SparklesIcon,
} from "@hugeicons/core-free-icons";
import { HugeiconsIcon } from "@hugeicons/react";
import { Button } from "~/components/ui/button";
import { Input } from "~/components/ui/input";
import { Textarea } from "~/components/ui/textarea";
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle, DialogTrigger } from "~/components/ui/dialog";
import { fixtureGoals, fixtureTasks } from "~/lib/fixtures/domain";
import { getLetterGrade } from "~/lib/scoring";

type Coach = "strict" | "balanced" | "friendly";
type Stage = "create" | "plan" | "verify" | "result";
type Difficulty = "Hard" | "Medium" | "Easy";

type PlanTask = {
  id: string;
  title: string;
  description: string;
  time: string;
  difficulty: Difficulty;
  completed: boolean;
};

const coachDetails: Record<Coach, { name: string; description: string; difficulty: Difficulty; voice: string }> = {
  strict: {
    name: "Strict and on point",
    description: "Direct prompts, higher standards, and focused questions.",
    difficulty: "Hard",
    voice: "Clear target. Keep moving.",
  },
  balanced: {
    name: "Balanced and practical",
    description: "Clear expectations with enough flexibility to keep momentum.",
    difficulty: "Medium",
    voice: "Stay curious, then make the next step concrete.",
  },
  friendly: {
    name: "Friendly and encouraging",
    description: "Warm nudges, practical steps, and confidence-building questions.",
    difficulty: "Easy",
    voice: "You have got this. One useful step at a time.",
  },
};

const questions = [
  { prompt: "What is the main purpose of this first step?", options: ["Create a clear foundation", "Finish everything at once", "Avoid making a plan"], answer: 0 },
  { prompt: "What makes a focused task easier to start?", options: ["A vague outcome", "A bounded next action", "More open tabs"], answer: 1 },
  { prompt: "What should happen after this review?", options: ["Choose the next useful action", "Delete the goal", "Skip reflection"], answer: 0 },
];

export function GoalWorkspace({ dialogOpen, onDialogOpenChange }: { dialogOpen?: boolean; onDialogOpenChange?: (open: boolean) => void }) {
  const [stage, setStage] = useState<Stage>("create");
  const [isCreateDialogOpen, setIsCreateDialogOpen] = useState(false);
  const [title, setTitle] = useState("");
  const [description, setDescription] = useState("");
  const [sourceUrl, setSourceUrl] = useState("");
  const [sourceName, setSourceName] = useState("");
  const [coach, setCoach] = useState<Coach>("friendly");
  const [startTime, setStartTime] = useState("09:00");
  const [taskCount, setTaskCount] = useState("3");
  const [planTasks, setPlanTasks] = useState<PlanTask[]>([]);
  const [activeTask, setActiveTask] = useState<PlanTask | null>(null);
  const [answers, setAnswers] = useState<number[]>([]);
  const [score, setScore] = useState(0);

  function setDialogOpen(open: boolean) {
    onDialogOpenChange?.(open);
    if (dialogOpen === undefined) setIsCreateDialogOpen(open);
  }

  function createPlan(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const difficulty = coachDetails[coach].difficulty;
    const taskTitles = ["Understand the foundation", "Practice the key idea", "Review and apply what you learned"];
    const generated = taskTitles.slice(0, Number(taskCount)).map((taskTitle, index) => ({
      id: `generated-${index}`,
      title: title.trim() ? `${taskTitle}: ${title.trim()}` : taskTitle,
      description: index === 0 ? description || "Build a clear foundation before adding complexity." : "Turn the source material into one concrete action.",
      time: addMinutes(startTime, index * 60),
      difficulty,
      completed: false,
    }));
    setPlanTasks(generated);
    setDialogOpen(false);
    setStage("plan");
  }

  function completeTask(task: PlanTask) {
    setPlanTasks((items) => items.map((item) => item.id === task.id ? { ...item, completed: true } : item));
    setActiveTask(task);
    setAnswers([]);
    setStage("verify");
  }

  function submitAnswers(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const correct = answers.reduce((total, answer, index) => total + (answer === questions[index].answer ? 1 : 0), 0);
    setScore(Math.round((correct / questions.length) * 100));
    setStage("result");
  }

  if (stage === "create") {
    const controlled = dialogOpen !== undefined;
    return <Dialog open={controlled ? dialogOpen : isCreateDialogOpen} onOpenChange={setDialogOpen}>
      {!controlled && <DialogTrigger render={<Button type="button"><HugeiconsIcon icon={SparklesIcon} data-icon="inline-start" aria-hidden="true" />Add a goal</Button>} />}
      <DialogContent className="max-w-3xl">
        <DialogHeader>
          <DialogTitle>Create a goal</DialogTitle>
          <DialogDescription>Give Personal enough context to draft tasks, times, and knowledge checks for you.</DialogDescription>
        </DialogHeader>
        <CreateGoalForm title={title} description={description} sourceUrl={sourceUrl} sourceName={sourceName} coach={coach} startTime={startTime} taskCount={taskCount} setTitle={setTitle} setDescription={setDescription} setSourceUrl={setSourceUrl} setSourceName={setSourceName} setCoach={setCoach} setStartTime={setStartTime} setTaskCount={setTaskCount} onSubmit={createPlan} />
      </DialogContent>
    </Dialog>;
  }

  if (stage === "verify" && activeTask) {
    return <VerificationPanel task={activeTask} answers={answers} setAnswers={setAnswers} onSubmit={submitAnswers} onBack={() => setStage("plan")} />;
  }

  if (stage === "result") {
    const passed = score >= 70;
    return <section className="mt-8 max-w-2xl rounded-2xl border border-border bg-card p-6 sm:p-8">
      <div className={`flex size-12 items-center justify-center rounded-full ${passed ? "bg-success/15 text-success" : "bg-warning/15 text-warning-text"}`}>
        <HugeiconsIcon icon={passed ? CheckmarkCircle02Icon : SparklesIcon} strokeWidth={1.8} aria-hidden="true" />
      </div>
      <h2 className="mt-6 font-heading text-2xl font-semibold">{passed ? "Knowledge check complete" : "Keep this one in progress"}</h2>
      <p className="mt-2 text-sm leading-6 text-muted-foreground">{passed ? "Your understanding is strong. The next task is ready when you are." : "You made a start. Review the task context and try again when you are ready."}</p>
      <p className="mt-6 font-heading text-5xl font-semibold tabular-nums">{score}%</p>
      <p className="mt-1 text-sm text-muted-foreground">Fixture score from 3 questions</p>
      <Button className="mt-8" onClick={() => setStage("plan")}>Return to task plan<HugeiconsIcon icon={ArrowRight01Icon} data-icon="inline-end" aria-hidden="true" /></Button>
    </section>;
  }

  return <GeneratedPlan title={title} coach={coach} sourceName={sourceName} tasks={planTasks} onChangeTime={(id, time) => setPlanTasks((items) => items.map((item) => item.id === id ? { ...item, time } : item))} onComplete={completeTask} onNewGoal={() => setStage("create")} />;
}

type CreateGoalFormProps = {
  title: string;
  description: string;
  sourceUrl: string;
  sourceName: string;
  coach: Coach;
  startTime: string;
  taskCount: string;
  setTitle: (value: string) => void;
  setDescription: (value: string) => void;
  setSourceUrl: (value: string) => void;
  setSourceName: (value: string) => void;
  setCoach: (value: Coach) => void;
  setStartTime: (value: string) => void;
  setTaskCount: (value: string) => void;
  onSubmit: (event: React.FormEvent<HTMLFormElement>) => void;
};

function CreateGoalForm(props: CreateGoalFormProps) {
  return <form onSubmit={props.onSubmit} className="mt-2 grid gap-5 sm:mt-4 sm:gap-6 lg:grid-cols-[1.2fr_0.8fr]">
    <section className="rounded-2xl border border-border bg-card p-4 sm:p-6 lg:p-8">
      <div className="flex items-start gap-3">
        <div className="flex size-10 items-center justify-center rounded-xl bg-accent text-accent-foreground"><HugeiconsIcon icon={SparklesIcon} strokeWidth={1.8} aria-hidden="true" /></div>
        <div><h2 className="font-heading text-lg font-semibold">Give the goal context</h2><p className="mt-1 text-sm leading-6 text-muted-foreground">Personal uses this context to draft a practical sequence of tasks.</p></div>
      </div>
      <div className="mt-8 space-y-5">
        <label className="block text-sm font-medium" htmlFor="goal-title">Goal title<Input id="goal-title" name="title" required value={props.title} onChange={(event) => props.setTitle(event.target.value)} placeholder="Learn conversational Spanish" className="mt-2 h-11 text-base" /></label>
        <label className="block text-sm font-medium" htmlFor="goal-description">Description<Textarea id="goal-description" name="description" value={props.description} onChange={(event) => props.setDescription(event.target.value)} placeholder="What should be different when this goal is complete?" rows={5} className="mt-2" /></label>
        <fieldset>
          <legend className="text-sm font-medium">Learning source <span className="font-normal text-muted-foreground">(optional)</span></legend>
          <div className="mt-3 grid gap-3 sm:grid-cols-2">
            <label className="flex cursor-pointer items-center gap-3 rounded-xl border border-border bg-background p-4 has-[:checked]:border-primary has-[:checked]:bg-accent"><input type="radio" name="source" defaultChecked value="link" className="accent-primary" /><HugeiconsIcon icon={Link01Icon} strokeWidth={1.8} aria-hidden="true" /><span className="text-sm font-medium">YouTube or web link</span></label>
            <label className="flex cursor-pointer items-center gap-3 rounded-xl border border-border bg-background p-4 has-[:checked]:border-primary has-[:checked]:bg-accent"><input type="radio" name="source" value="file" className="accent-primary" /><HugeiconsIcon icon={FileUploadIcon} strokeWidth={1.8} aria-hidden="true" /><span className="text-sm font-medium">Upload a file</span></label>
          </div>
          <Input type="url" value={props.sourceUrl} onChange={(event) => props.setSourceUrl(event.target.value)} placeholder="https://youtube.com/watch?v=..." aria-label="Learning source link" className="mt-3 h-11 text-base" />
          <label className="mt-3 flex cursor-pointer items-center gap-2 rounded-lg border border-dashed border-border px-3 py-2 text-sm text-muted-foreground"><HugeiconsIcon icon={FileUploadIcon} strokeWidth={1.8} aria-hidden="true" /><span>{props.sourceName || "Choose a PDF, notes, or transcript"}</span><input type="file" className="sr-only" accept=".pdf,.txt,.md" onChange={(event) => props.setSourceName(event.target.files?.[0]?.name ?? "")} /></label>
        </fieldset>
      </div>
    </section>
    <aside className="space-y-6">
      <section className="rounded-2xl border border-border bg-card p-4 sm:p-6"><h2 className="font-heading text-lg font-semibold">Build the rhythm</h2><div className="mt-5 space-y-5"><label className="block text-sm font-medium" htmlFor="start-time">Start time<input id="start-time" type="time" value={props.startTime} onChange={(event) => props.setStartTime(event.target.value)} className="mt-2 h-11 w-full rounded-lg border border-input bg-input/30 px-3 text-base" /></label><label className="block text-sm font-medium" htmlFor="task-count">Tasks to generate<select id="task-count" value={props.taskCount} onChange={(event) => props.setTaskCount(event.target.value)} className="mt-2 h-11 w-full rounded-lg border border-input bg-input/30 px-3 text-base"><option value="3">3 tasks</option><option value="2">2 tasks</option><option value="1">1 task</option></select></label><p className="text-xs leading-5 text-muted-foreground">You can edit each task time after the plan is generated.</p></div></section>
      <section className="rounded-2xl border border-border bg-card p-4 sm:p-6"><h2 className="font-heading text-lg font-semibold">Choose a coach</h2><div className="mt-4 grid gap-3">{(Object.keys(coachDetails) as Coach[]).map((value) => <label key={value} className={`cursor-pointer rounded-xl border p-4 transition-[border-color,background-color] duration-200 ${props.coach === value ? "border-primary bg-accent" : "border-border"}`}><input type="radio" name="coach" value={value} checked={props.coach === value} onChange={() => props.setCoach(value)} className="sr-only" /><span className="block text-sm font-semibold">{coachDetails[value].name}</span><span className="mt-1 block text-xs leading-5 text-muted-foreground">{coachDetails[value].description}</span><span className="mt-3 inline-flex rounded-full bg-muted px-2 py-1 text-xs text-muted-foreground">Questions: {coachDetails[value].difficulty}</span></label>)}</div></section>
      <Button type="submit" className="w-full">Generate my task plan<HugeiconsIcon icon={ArrowRight01Icon} data-icon="inline-end" aria-hidden="true" /></Button>
    </aside>
  </form>;
}

function GeneratedPlan({ title, coach, sourceName, tasks, onChangeTime, onComplete, onNewGoal }: { title: string; coach: Coach; sourceName: string; tasks: PlanTask[]; onChangeTime: (id: string, time: string) => void; onComplete: (task: PlanTask) => void; onNewGoal: () => void }) {
  return <section className="mt-8">
    <div className="rounded-2xl border border-primary/40 bg-accent/50 p-5 sm:p-6"><div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between"><div><p className="text-sm font-medium text-primary">Plan generated</p><h2 className="mt-1 font-heading text-xl font-semibold">{title || "Your first learning plan"}</h2><p className="mt-1 text-sm text-muted-foreground">{coachDetails[coach].voice}{sourceName ? ` Source: ${sourceName}.` : ""}</p></div><HugeiconsIcon icon={SparklesIcon} className="hidden size-8 text-primary sm:block" strokeWidth={1.6} aria-hidden="true" /></div></div>
    <div className="mt-8 flex items-center justify-between gap-4"><div><h2 className="font-heading text-lg font-semibold">Generated tasks</h2><p className="mt-1 text-sm text-muted-foreground">Edit the time any time. Complete a task to open its knowledge check.</p></div><Button type="button" variant="outline" size="sm" onClick={onNewGoal}>New goal</Button></div>
    <div className="mt-3 divide-y divide-border overflow-hidden rounded-xl border border-border bg-card">{tasks.map((task) => { const score = task.completed ? 85 : 0; const grade = getLetterGrade(score); return <div key={task.id} className="flex flex-col gap-4 p-4 sm:flex-row sm:items-center"><HugeiconsIcon icon={task.completed ? CheckmarkCircle02Icon : CircleIcon} className={task.completed ? "text-success" : "text-muted-foreground"} strokeWidth={1.8} aria-hidden="true" /><div className="min-w-0 flex-1"><p className={task.completed ? "text-sm text-muted-foreground line-through" : "text-sm font-medium"}>{task.title}</p><p className="mt-1 text-sm leading-5 text-muted-foreground">{task.description}</p><div className="mt-2 flex flex-wrap gap-2"><span className="inline-flex rounded-full bg-muted px-2 py-1 text-xs text-muted-foreground">{task.difficulty} questions</span><span className="inline-flex rounded-full bg-accent px-2 py-1 text-xs font-medium text-accent-foreground">{grade} grade · {score}/100</span></div></div><div className="flex items-center gap-2"><label className="sr-only" htmlFor={`time-${task.id}`}>Time for {task.title}</label><Input id={`time-${task.id}`} type="time" value={task.time} onChange={(event) => onChangeTime(task.id, event.target.value)} className="h-10 w-28" />{task.completed ? <span className="text-sm font-medium text-success">Completed</span> : <Button type="button" size="sm" onClick={() => onComplete(task)}>Complete</Button>}</div></div>; })}</div>
  </section>;
}

function VerificationPanel({ task, answers, setAnswers, onSubmit, onBack }: { task: PlanTask; answers: number[]; setAnswers: (answers: number[]) => void; onSubmit: (event: React.FormEvent<HTMLFormElement>) => void; onBack: () => void }) {
  return <form onSubmit={onSubmit} className="mt-8 max-w-3xl"><div className="rounded-2xl border border-primary/40 bg-accent/50 p-5 sm:p-6"><p className="text-sm font-medium text-primary">Task completed</p><h2 className="mt-2 font-heading text-2xl font-semibold">Show what stayed with you</h2><p className="mt-2 text-sm leading-6 text-muted-foreground">A few questions were generated from “{task.title}”. Your answers will be graded after submission.</p></div><div className="mt-6 space-y-4">{questions.map((question, index) => <fieldset key={question.prompt} className="rounded-xl border border-border bg-card p-5"><legend className="max-w-full px-1 text-sm font-semibold leading-6">{index + 1}. {question.prompt}</legend><div className="mt-4 grid gap-2">{question.options.map((option, optionIndex) => <label key={option} className="flex cursor-pointer items-start gap-3 rounded-lg border border-border p-3 text-sm has-[:checked]:border-primary has-[:checked]:bg-accent"><input type="radio" name={`question-${index}`} required checked={answers[index] === optionIndex} onChange={() => { const next = [...answers]; next[index] = optionIndex; setAnswers(next); }} className="mt-0.5 accent-primary" />{option}</label>)}</div></fieldset>)}</div><div className="mt-6 flex flex-col-reverse gap-2 sm:flex-row sm:justify-between"><Button type="button" variant="ghost" onClick={onBack}>Back to task plan</Button><Button type="submit">Grade my answers<HugeiconsIcon icon={ArrowRight01Icon} data-icon="inline-end" aria-hidden="true" /></Button></div></form>;
}

function addMinutes(time: string, minutes: number) {
  const [hours, mins] = time.split(":").map(Number);
  const total = (hours * 60 + mins + minutes) % (24 * 60);
  return `${Math.floor(total / 60).toString().padStart(2, "0")}:${(total % 60).toString().padStart(2, "0")}`;
}

export function ExistingGoalSummary() {
  return <div className="mt-8 grid gap-4 md:grid-cols-2">{fixtureGoals.map((goal) => <article key={goal.id} className="rounded-xl border border-border bg-card p-5"><p className="text-xs font-medium text-primary">{goal.category}</p><h2 className="mt-2 font-heading text-lg font-semibold">{goal.name}</h2><p className="mt-2 text-sm leading-6 text-muted-foreground">{goal.description}</p><div className="mt-5 h-2 overflow-hidden rounded-full bg-muted"><div className="h-full rounded-full bg-primary" style={{ width: `${goal.progress}%` }} /></div><p className="mt-2 text-xs text-muted-foreground">{goal.progress}% complete</p></article>)}</div>;
}

export function FixtureTaskCount() {
  return <span className="text-sm text-muted-foreground">{fixtureTasks.length} tasks across your current goals</span>;
}
