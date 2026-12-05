package dtos

import "time"

type DailyFocusPointDTO struct {
	Date           string `json:"date"`
	DayLabel       string `json:"day_label"`
	FocusedSeconds int    `json:"focused_seconds"`
}

type WeeklyInsightsResponse struct {
	WeekStart                time.Time            `json:"week_start"`
	WeekEnd                  time.Time            `json:"week_end"`
	StreakDays               int                  `json:"streak_days"`
	TotalFocusSeconds        int                  `json:"total_focus_seconds"`
	PreviousWeekFocusSeconds int                  `json:"previous_week_focus_seconds"`
	WeekOverWeekPct          int                  `json:"week_over_week_pct"`
	HasPreviousWeek          bool                 `json:"has_previous_week"`
	DailyFocus               []DailyFocusPointDTO `json:"daily_focus"`
	GoalsCompletedPct        int                  `json:"goals_completed_pct"`
	ActiveGoalsCount         int                  `json:"active_goals_count"`
	RemainingGoalsCount      int                  `json:"remaining_goals_count"`
	BestWindowStartHour      *int                 `json:"best_window_start_hour,omitempty"`
	BestWindowEndHour        *int                 `json:"best_window_end_hour,omitempty"`
	DeepWorkPct              int                  `json:"deep_work_pct"`
	TaskSwitchingPct         int                  `json:"task_switching_pct"`
	IdleTimePct              int                  `json:"idle_time_pct"`
	QuizAccuracyPct          int                  `json:"quiz_accuracy_pct"`
	QuizAnsweredCount        int                  `json:"quiz_answered_count"`
	NeedsReviewTasksCount    int                  `json:"needs_review_tasks_count"`
	QuizAdvice               string               `json:"quiz_advice"`
}
