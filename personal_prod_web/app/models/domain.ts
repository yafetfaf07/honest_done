export type TaskStatus = "upcoming" | "in_progress" | "completed" | "partially_completed" | "failed";

export type Task = {
  id: string;
  goalId: string;
  title: string;
  description: string;
  scheduleTime: string;
  estimatedDurationMinutes: number;
  status: TaskStatus;
  topicCategory: string;
};

export type Goal = {
  id: string;
  name: string;
  description: string;
  category: string;
  progress: number;
  coreWhy: string;
};

export type User = {
  id: string;
  name: string;
  email: string;
  persona: "steady" | "direct" | "warm";
  coreWhy: string;
};

export type VerificationResult = {
  score: number;
  label: "Completed" | "Partially completed" | "Failed";
  streakDelta: number;
};
