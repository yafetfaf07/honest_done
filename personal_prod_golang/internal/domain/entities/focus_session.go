package entities

import "time"

const (
	FocusStatusRunning   = "running"
	FocusStatusPaused    = "paused"
	FocusStatusCompleted = "completed"
	FocusStatusAbandoned = "abandoned"
)

type FocusSession struct {
	ID             string
	UserID         string
	GoalID         *string
	TaskID         *string
	Title          string
	Status         string
	PlannedMinutes int
	StartedAt      time.Time
	EndedAt        *time.Time
	PausedAt       *time.Time
	FocusedSeconds int
	PausedSeconds  int
	PauseCount     int
	SwitchCount    int
}
