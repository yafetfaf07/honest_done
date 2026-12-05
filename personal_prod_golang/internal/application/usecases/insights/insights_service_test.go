package insights

import (
	"context"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
)

type stubFocusRepo struct {
	sessions []entities.FocusSession
}

func (s *stubFocusRepo) Create(context.Context, *entities.FocusSession) (*entities.FocusSession, error) {
	return nil, nil
}
func (s *stubFocusRepo) GetByID(context.Context, string) (*entities.FocusSession, error) {
	return nil, interfaces.ErrNotFound
}
func (s *stubFocusRepo) GetActiveByUserID(context.Context, string) (*entities.FocusSession, error) {
	return nil, interfaces.ErrNotFound
}
func (s *stubFocusRepo) Update(context.Context, *entities.FocusSession) (*entities.FocusSession, error) {
	return nil, nil
}
func (s *stubFocusRepo) ListByUserAndRange(_ context.Context, _ string, from, to time.Time) ([]entities.FocusSession, error) {
	var out []entities.FocusSession
	for _, sess := range s.sessions {
		if !sess.StartedAt.Before(from) && sess.StartedAt.Before(to) {
			out = append(out, sess)
		}
	}
	return out, nil
}

type stubGoalRepo struct {
	goals  []entities.Goal
	counts []entities.GoalTaskCounts
}

func (g *stubGoalRepo) Create(context.Context, *entities.Goal) (*entities.Goal, error) { return nil, nil }
func (g *stubGoalRepo) GetGoalByUserId(context.Context, string) ([]entities.Goal, error) {
	return g.goals, nil
}
func (g *stubGoalRepo) GetGoalById(context.Context, string) (*entities.Goal, error) {
	return nil, interfaces.ErrNotFound
}
func (g *stubGoalRepo) GetTaskCountsByGoalIds(context.Context, []string) ([]entities.GoalTaskCounts, error) {
	return g.counts, nil
}
func (g *stubGoalRepo) GetUserIdByGoalId(context.Context, string) (string, error) { return "", nil }
func (g *stubGoalRepo) Update(context.Context, *entities.Goal) (*entities.Goal, error) {
	return nil, nil
}
func (g *stubGoalRepo) DeleteById(context.Context, string) error { return nil }

type stubTaskRepo struct {
	tasks []entities.Task
}

func (t *stubTaskRepo) CreateTask(context.Context, *entities.Task) (*entities.Task, error) {
	return nil, nil
}
func (t *stubTaskRepo) CreateTasks(context.Context, []*entities.Task) (*[]entities.Task, error) {
	return nil, nil
}
func (t *stubTaskRepo) GetTaskByUserId(context.Context, string) (*[]entities.Task, error) {
	return &t.tasks, nil
}
func (t *stubTaskRepo) FindTasksWithin5Minutes(context.Context) (*[]entities.Task, error) {
	return nil, nil
}
func (t *stubTaskRepo) GetUserIdByTaskId(context.Context, string) (string, error) { return "", nil }
func (t *stubTaskRepo) GetUserIdByGoalId(context.Context, string) (string, error) { return "", nil }
func (t *stubTaskRepo) UpdateTaskStatus(context.Context, string, string) (*entities.Task, error) {
	return nil, nil
}
func (t *stubTaskRepo) DeleteById(context.Context, string) error { return nil }

func TestWeeklyInsightsAggregation(t *testing.T) {
	// Wednesday, Dec 2, 2026 in UTC+3 (Monday is Nov 30, 2026)
	now := time.Date(2026, 12, 2, 19, 0, 0, 0, utc3Location)
	userID := uuid.New().String()
	g1 := uuid.New().String()
	g2 := uuid.New().String()

	focusRepo := &stubFocusRepo{
		sessions: []entities.FocusSession{
			// Previous week: 1h
			{
				UserID:         userID,
				Status:         entities.FocusStatusCompleted,
				StartedAt:      time.Date(2026, 11, 25, 18, 30, 0, 0, utc3Location),
				FocusedSeconds: 3600,
			},
			// This week Monday: 1h at 18:00
			{
				UserID:         userID,
				Status:         entities.FocusStatusCompleted,
				StartedAt:      time.Date(2026, 11, 30, 18, 0, 0, 0, utc3Location),
				FocusedSeconds: 3600,
				PausedSeconds:  600,
				SwitchCount:    2,
			},
			// This week Tuesday: 1h at 18:30
			{
				UserID:         userID,
				Status:         entities.FocusStatusCompleted,
				StartedAt:      time.Date(2026, 12, 1, 18, 30, 0, 0, utc3Location),
				FocusedSeconds: 3600,
			},
			// This week Wednesday: 30m at 10:00
			{
				UserID:         userID,
				Status:         entities.FocusStatusCompleted,
				StartedAt:      time.Date(2026, 12, 2, 10, 0, 0, 0, utc3Location),
				FocusedSeconds: 1800,
			},
		},
	}

	goalRepo := &stubGoalRepo{
		goals: []entities.Goal{
			{ID: g1, Name: "React"},
			{ID: g2, Name: "Golang"},
		},
		counts: []entities.GoalTaskCounts{
			{GoalID: g1, Total: 4, Completed: 4}, // 100%
			{GoalID: g2, Total: 4, Completed: 2}, // 50%
		},
	}

	svc := NewInsightsService(focusRepo, goalRepo, &stubTaskRepo{})
	svc.now = func() time.Time { return now }

	res, err := svc.GetWeeklyInsights(context.Background(), userID, "")
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}

	if res.TotalFocusSeconds != 9000 {
		t.Fatalf("expected 9000s total, got %d", res.TotalFocusSeconds)
	}
	if res.WeekOverWeekPct != 150 || !res.HasPreviousWeek {
		t.Fatalf("expected +150%% vs last week, got %d%% (hasPrev=%v)", res.WeekOverWeekPct, res.HasPreviousWeek)
	}
	if res.StreakDays != 3 {
		t.Fatalf("expected 3-day streak, got %d", res.StreakDays)
	}
	if res.GoalsCompletedPct != 75 || res.RemainingGoalsCount != 1 {
		t.Fatalf("expected 75%% goals / 1 remaining, got %d%% / %d", res.GoalsCompletedPct, res.RemainingGoalsCount)
	}
	if res.BestWindowStartHour == nil || *res.BestWindowStartHour != 18 || *res.BestWindowEndHour != 20 {
		t.Fatalf("expected 18-20 window, got %v-%v", res.BestWindowStartHour, res.BestWindowEndHour)
	}
	if res.DeepWorkPct+res.TaskSwitchingPct+res.IdleTimePct != 100 {
		t.Fatalf("quality must sum to 100, got %d+%d+%d", res.DeepWorkPct, res.TaskSwitchingPct, res.IdleTimePct)
	}
}
