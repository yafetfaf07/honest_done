import type { Goal, Task, User } from "~/models/domain";

export const fixtureUser: User = {
  id: "user-demo",
  name: "Alex",
  email: "alex@example.com",
  persona: "steady",
  coreWhy: "I want to make thoughtful work easier to return to.",
};

export const fixtureGoals: Goal[] = [
  { id: "goal-product", name: "Build Personal", description: "Turn a meaningful idea into a calm daily practice.", category: "Creative work", progress: 68, coreWhy: "I want to build something useful and humane." },
  { id: "goal-health", name: "Protect my energy", description: "Create a repeatable rhythm for rest and movement.", category: "Wellbeing", progress: 42, coreWhy: "I do my best work when I have room to think." },
];

export const fixtureTasks: Task[] = [
  { id: "task-contract", goalId: "goal-product", title: "Review the API contract", description: "Mark the current endpoint behavior and the gaps the web client must bridge.", scheduleTime: "09:00", estimatedDurationMinutes: 30, status: "completed", topicCategory: "Planning" },
  { id: "task-slice", goalId: "goal-product", title: "Write the first focused slice", description: "Build one useful part of the shell and validate it before widening scope.", scheduleTime: "11:30", estimatedDurationMinutes: 45, status: "in_progress", topicCategory: "Deep work" },
  { id: "task-tomorrow", goalId: "goal-product", title: "Plan tomorrow's deep work", description: "Choose the next smallest step and give it a place on the calendar.", scheduleTime: "16:00", estimatedDurationMinutes: 20, status: "upcoming", topicCategory: "Reflection" },
];
