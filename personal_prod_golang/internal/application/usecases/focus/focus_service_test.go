package focus

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
)

type fakeFocusRepo struct {
	sessions map[string]*entities.FocusSession
}

func newFakeFocusRepo() *fakeFocusRepo {
	return &fakeFocusRepo{sessions: map[string]*entities.FocusSession{}}
}

func (f *fakeFocusRepo) Create(_ context.Context, s *entities.FocusSession) (*entities.FocusSession, error) {
	cp := *s
	cp.ID = uuid.New().String()
	f.sessions[cp.ID] = &cp
	return &cp, nil
}

func (f *fakeFocusRepo) GetByID(_ context.Context, id string) (*entities.FocusSession, error) {
	s, ok := f.sessions[id]
	if !ok {
		return nil, interfaces.ErrNotFound
	}
	cp := *s
	return &cp, nil
}

func (f *fakeFocusRepo) GetActiveByUserID(_ context.Context, userID string) (*entities.FocusSession, error) {
	for _, s := range f.sessions {
		if s.UserID == userID && (s.Status == entities.FocusStatusRunning || s.Status == entities.FocusStatusPaused) {
			cp := *s
			return &cp, nil
		}
	}
	return nil, interfaces.ErrNotFound
}

func (f *fakeFocusRepo) Update(_ context.Context, s *entities.FocusSession) (*entities.FocusSession, error) {
	cp := *s
	f.sessions[cp.ID] = &cp
	return &cp, nil
}

func (f *fakeFocusRepo) ListByUserAndRange(_ context.Context, userID string, from, to time.Time) ([]entities.FocusSession, error) {
	var out []entities.FocusSession
	for _, s := range f.sessions {
		if s.UserID == userID && !s.StartedAt.Before(from) && s.StartedAt.Before(to) {
			out = append(out, *s)
		}
	}
	return out, nil
}

func TestFocusLifecyclePauseResumeFinish(t *testing.T) {
	repo := newFakeFocusRepo()
	svc := NewFocusService(repo, nil, nil)

	clock := time.Date(2026, 12, 1, 18, 0, 0, 0, time.UTC)
	svc.now = func() time.Time { return clock }

	userID := uuid.New().String()
	ctx := context.Background()

	started, err := svc.Start(ctx, &dtos.StartFocusRequest{Title: "Deep Work", PlannedMinutes: 45}, userID)
	if err != nil {
		t.Fatalf("start failed: %v", err)
	}
	if started.Status != entities.FocusStatusRunning || started.PlannedMinutes != 45 {
		t.Fatalf("unexpected start state: %+v", started)
	}

	// Second concurrent start must fail with ErrActiveSessionExists.
	if _, err := svc.Start(ctx, &dtos.StartFocusRequest{Title: "Overlap"}, userID); !errors.Is(err, ErrActiveSessionExists) {
		t.Fatalf("expected ErrActiveSessionExists, got %v", err)
	}

	// Work 10m, pause 5m, resume and work 15m -> 25m focused, 5m paused.
	clock = clock.Add(10 * time.Minute)
	if _, err := svc.Pause(ctx, started.ID, userID); err != nil {
		t.Fatalf("pause failed: %v", err)
	}

	clock = clock.Add(5 * time.Minute)
	if _, err := svc.Resume(ctx, started.ID, userID); err != nil {
		t.Fatalf("resume failed: %v", err)
	}

	clock = clock.Add(15 * time.Minute)
	finished, err := svc.Finish(ctx, started.ID, userID, &dtos.FinishFocusRequest{SwitchCount: 2})
	if err != nil {
		t.Fatalf("finish failed: %v", err)
	}
	if finished.Status != entities.FocusStatusCompleted {
		t.Fatalf("expected completed, got %s", finished.Status)
	}
	if finished.FocusedSeconds != 25*60 || finished.PausedSeconds != 5*60 {
		t.Fatalf("expected 1500s focused / 300s paused, got %ds / %ds", finished.FocusedSeconds, finished.PausedSeconds)
	}
	if finished.PauseCount != 1 || finished.SwitchCount != 2 {
		t.Fatalf("unexpected counts: pauses=%d switches=%d", finished.PauseCount, finished.SwitchCount)
	}
}

func TestShortFinishMarkedAbandoned(t *testing.T) {
	repo := newFakeFocusRepo()
	svc := NewFocusService(repo, nil, nil)

	clock := time.Date(2026, 12, 1, 18, 0, 0, 0, time.UTC)
	svc.now = func() time.Time { return clock }

	userID := uuid.New().String()
	ctx := context.Background()

	started, err := svc.Start(ctx, &dtos.StartFocusRequest{}, userID)
	if err != nil {
		t.Fatalf("start failed: %v", err)
	}
	clock = clock.Add(20 * time.Second)
	res, err := svc.Finish(ctx, started.ID, userID, nil)
	if err != nil {
		t.Fatalf("finish failed: %v", err)
	}
	if res.Status != entities.FocusStatusAbandoned {
		t.Fatalf("expected short session to be abandoned, got %s", res.Status)
	}
}
