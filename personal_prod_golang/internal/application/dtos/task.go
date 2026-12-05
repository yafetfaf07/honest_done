package dtos

import "time"

const (
	TaskStatusPending   = "pending"
	TaskStatusCompleted = "completed"
)

type CreateTask struct {
	Title        string    `json:"title" binding:"required"`
	ScheduleTime time.Time `json:"schedule_time" binding:"required"`
	CompleteTime time.Time `json:"complete_time"`
}

// GenerateTasksRequest is the payload for the bulk task-generation endpoint.
// For now the tasks are fixed at 5 per call; later the LLM will produce them.
type GenerateTasksRequest struct {
	// Count is optional and defaults to the fixed batch size of 5.
	Count int `json:"count"`
	// StartDate is when the first task is scheduled. Defaults to today.
	StartDate time.Time `json:"start_date"`
	// MaterialMarkdown holds compact Markdown extracted from an uploaded PDF or DOCX.
	MaterialMarkdown string `json:"material_markdown,omitempty"`
}

type GetTasks struct {
	Id           string     `json:"id"`
	Title        string     `json:"title"`
	ScheduleTime time.Time  `json:"schedule_time"`
	CompleteTime time.Time  `json:"complete_time"`
	EndDate      *time.Time `json:"end_date"`
	Status       string     `json:"status"`
	GoalId       string     `json:"goal_id"`
	QuizTotal    int        `json:"quiz_total"`
	QuizAnswered int        `json:"quiz_answered"`
	QuizCorrect  int        `json:"quiz_correct"`
	QuizScorePct int        `json:"quiz_score_pct"`
}
