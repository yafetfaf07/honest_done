import type { Goal, Task, TaskStatus } from "~/models/domain";

export type LetterGrade = "A" | "B" | "C" | "D" | "F";

export type ScoredTask = Task & {
  score: number;
  grade: LetterGrade;
};

const statusScores: Record<TaskStatus, number> = {
  upcoming: 0,
  in_progress: 50,
  completed: 85,
  partially_completed: 65,
  failed: 25,
};

export function getLetterGrade(score: number): LetterGrade {
  if (score >= 90) return "A";
  if (score >= 80) return "B";
  if (score >= 70) return "C";
  if (score >= 60) return "D";
  return "F";
}

export function getTaskScore(task: Task, verificationScore?: number) {
  const score = verificationScore ?? statusScores[task.status];
  return Math.max(0, Math.min(100, Math.round(score)));
}

export function scoreTasks(tasks: Task[], verificationScores: Record<string, number> = {}): ScoredTask[] {
  return tasks.map((task) => {
    const score = getTaskScore(task, verificationScores[task.id]);
    return { ...task, score, grade: getLetterGrade(score) };
  });
}

export function getGoalAchievement(goal: Goal, tasks: Task[], verificationScores: Record<string, number> = {}) {
  const goalTasks = tasks.filter((task) => task.goalId === goal.id);
  if (!goalTasks.length) return Math.round(goal.progress);
  return Math.round(scoreTasks(goalTasks, verificationScores).reduce((total, task) => total + task.score, 0) / goalTasks.length);
}

export function getAverageTaskScore(tasks: Task[], verificationScores: Record<string, number> = {}) {
  if (!tasks.length) return 0;
  return Math.round(scoreTasks(tasks, verificationScores).reduce((total, task) => total + task.score, 0) / tasks.length);
}