package entities

import "time"

type DailyFocusPoint struct {
	Date           time.Time
	DayLabel       string
	FocusedSeconds int
}

type QuizAnalytics struct {
	AnsweredQuestions int
	CorrectQuestions  int
	NeedsReviewTasks  int
}

type WeeklyInsights struct {
	WeekStart                time.Time
	WeekEnd                  time.Time
	StreakDays               int
	TotalFocusSeconds        int
	PreviousWeekFocusSeconds int
	WeekOverWeekPct          int
	HasPreviousWeek          bool
	DailyFocus               []DailyFocusPoint
	GoalsCompletedPct        int
	ActiveGoalsCount         int
	RemainingGoalsCount      int
	BestWindowStartHour      *int
	BestWindowEndHour        *int
	DeepWorkPct              int
	TaskSwitchingPct         int
	IdleTimePct              int
}
