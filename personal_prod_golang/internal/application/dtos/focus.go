package dtos

import "time"

type StartFocusRequest struct {
	Title          string  `json:"title"`
	GoalID         *string `json:"goal_id,omitempty"`
	TaskID         *string `json:"task_id,omitempty"`
	PlannedMinutes int     `json:"planned_minutes"`
}

type FinishFocusRequest struct {
	SwitchCount int `json:"switch_count"`
}

type FocusSessionResponse struct {
	ID             string     `json:"id"`
	UserID         string     `json:"user_id"`
	GoalID         *string    `json:"goal_id,omitempty"`
	TaskID         *string    `json:"task_id,omitempty"`
	Title          string     `json:"title"`
	Status         string     `json:"status"`
	PlannedMinutes int        `json:"planned_minutes"`
	StartedAt      time.Time  `json:"started_at"`
	EndedAt        *time.Time `json:"ended_at,omitempty"`
	PausedAt       *time.Time `json:"paused_at,omitempty"`
	FocusedSeconds int        `json:"focused_seconds"`
	PausedSeconds  int        `json:"paused_seconds"`
	PauseCount     int        `json:"pause_count"`
	SwitchCount    int        `json:"switch_count"`
}
