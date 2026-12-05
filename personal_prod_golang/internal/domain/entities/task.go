package entities

import "time"

type Task struct {
	ID            string
	Title         string
	ScheduleTime  time.Time
	CompletedTime time.Time
	// EndDate is the deadline for the task. For LLM-generated task batches it
	// is auto-assigned and can never surpass the parent goal's target date.
	EndDate time.Time
	Status       string
	GoalID       string
	QuizTotal    int
	QuizAnswered int
	QuizCorrect  int
}
