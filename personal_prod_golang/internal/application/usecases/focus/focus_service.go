package focus

import (
	"context"
	"errors"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
)

const (
	defaultPlannedMinutes = 25
	maxPlannedMinutes     = 480 // 8 hours
	maxFocusedSeconds     = 8 * 3600
	minCompletedSeconds   = 60
)

var (
	ErrActiveSessionExists = errors.New("an active focus session already exists")
	ErrSessionNotFound     = errors.New("focus session not found")
	ErrSessionForbidden    = errors.New("focus session does not belong to user")
	ErrInvalidTransition   = errors.New("invalid focus session state transition")
	ErrInvalidID           = errors.New("invalid identifier")
	ErrTargetNotFound      = errors.New("referenced goal or task not found")
	ErrTargetForbidden     = errors.New("referenced goal or task does not belong to user")
)

type FocusService struct {
	focusRepo interfaces.IFocusSessionRepo
	goalRepo  interfaces.IGoalRepo
	taskRepo  interfaces.ITaskRepo
	now       func() time.Time
}

func NewFocusService(focusRepo interfaces.IFocusSessionRepo, goalRepo interfaces.IGoalRepo, taskRepo interfaces.ITaskRepo) *FocusService {
	return &FocusService{
		focusRepo: focusRepo,
		goalRepo:  goalRepo,
		taskRepo:  taskRepo,
		now:       time.Now,
	}
}

func (s *FocusService) Start(ctx context.Context, req *dtos.StartFocusRequest, userID string) (*dtos.FocusSessionResponse, error) {
	if _, err := uuid.Parse(userID); err != nil {
		return nil, ErrInvalidID
	}

	// Enforce single active session per user.
	existing, err := s.focusRepo.GetActiveByUserID(ctx, userID)
	if err == nil && existing != nil {
		return nil, ErrActiveSessionExists
	}
	if err != nil && !errors.Is(err, interfaces.ErrNotFound) {
		return nil, err
	}

	// Validate optional GoalID ownership.
	var goalID *string
	if req.GoalID != nil && strings.TrimSpace(*req.GoalID) != "" {
		gid := strings.TrimSpace(*req.GoalID)
		if _, err := uuid.Parse(gid); err != nil {
			return nil, ErrInvalidID
		}
		owner, err := s.goalRepo.GetUserIdByGoalId(ctx, gid)
		if err != nil {
			if errors.Is(err, interfaces.ErrNotFound) {
				return nil, ErrTargetNotFound
			}
			return nil, err
		}
		if owner != userID {
			return nil, ErrTargetForbidden
		}
		goalID = &gid
	}

	// Validate optional TaskID ownership.
	var taskID *string
	if req.TaskID != nil && strings.TrimSpace(*req.TaskID) != "" {
		tid := strings.TrimSpace(*req.TaskID)
		if _, err := uuid.Parse(tid); err != nil {
			return nil, ErrInvalidID
		}
		owner, err := s.taskRepo.GetUserIdByTaskId(ctx, tid)
		if err != nil {
			if errors.Is(err, interfaces.ErrNotFound) {
				return nil, ErrTargetNotFound
			}
			return nil, err
		}
		if owner != userID {
			return nil, ErrTargetForbidden
		}
		taskID = &tid
	}

	title := strings.TrimSpace(req.Title)
	if title == "" {
		title = "Focus Session"
	}

	planned := req.PlannedMinutes
	if planned <= 0 {
		planned = defaultPlannedMinutes
	}
	if planned > maxPlannedMinutes {
		planned = maxPlannedMinutes
	}

	created, err := s.focusRepo.Create(ctx, &entities.FocusSession{
		UserID:         userID,
		GoalID:         goalID,
		TaskID:         taskID,
		Title:          title,
		Status:         entities.FocusStatusRunning,
		PlannedMinutes: planned,
		StartedAt:      s.now(),
	})
	if err != nil {
		return nil, err
	}
	return toResponse(created), nil
}

func (s *FocusService) GetActive(ctx context.Context, userID string) (*dtos.FocusSessionResponse, error) {
	if _, err := uuid.Parse(userID); err != nil {
		return nil, ErrInvalidID
	}
	session, err := s.focusRepo.GetActiveByUserID(ctx, userID)
	if err != nil {
		if errors.Is(err, interfaces.ErrNotFound) {
			return nil, ErrSessionNotFound
		}
		return nil, err
	}
	return toResponse(session), nil
}

func (s *FocusService) Pause(ctx context.Context, sessionID string, userID string) (*dtos.FocusSessionResponse, error) {
	session, err := s.loadOwned(ctx, sessionID, userID)
	if err != nil {
		return nil, err
	}
	if session.Status != entities.FocusStatusRunning {
		return nil, ErrInvalidTransition
	}

	now := s.now()
	session.Status = entities.FocusStatusPaused
	session.PausedAt = &now
	session.PauseCount++

	updated, err := s.focusRepo.Update(ctx, session)
	if err != nil {
		return nil, err
	}
	return toResponse(updated), nil
}

func (s *FocusService) Resume(ctx context.Context, sessionID string, userID string) (*dtos.FocusSessionResponse, error) {
	session, err := s.loadOwned(ctx, sessionID, userID)
	if err != nil {
		return nil, err
	}
	if session.Status != entities.FocusStatusPaused {
		return nil, ErrInvalidTransition
	}

	now := s.now()
	if session.PausedAt != nil {
		delta := int(now.Sub(*session.PausedAt).Seconds())
		if delta > 0 {
			session.PausedSeconds += delta
		}
	}
	session.PausedAt = nil
	session.Status = entities.FocusStatusRunning

	updated, err := s.focusRepo.Update(ctx, session)
	if err != nil {
		return nil, err
	}
	return toResponse(updated), nil
}

func (s *FocusService) Finish(ctx context.Context, sessionID string, userID string, req *dtos.FinishFocusRequest) (*dtos.FocusSessionResponse, error) {
	return s.end(ctx, sessionID, userID, entities.FocusStatusCompleted, req)
}

func (s *FocusService) Abandon(ctx context.Context, sessionID string, userID string) (*dtos.FocusSessionResponse, error) {
	return s.end(ctx, sessionID, userID, entities.FocusStatusAbandoned, nil)
}

func (s *FocusService) end(ctx context.Context, sessionID string, userID string, targetStatus string, req *dtos.FinishFocusRequest) (*dtos.FocusSessionResponse, error) {
	session, err := s.loadOwned(ctx, sessionID, userID)
	if err != nil {
		return nil, err
	}
	if session.Status != entities.FocusStatusRunning && session.Status != entities.FocusStatusPaused {
		return nil, ErrInvalidTransition
	}

	now := s.now()
	if session.Status == entities.FocusStatusPaused && session.PausedAt != nil {
		delta := int(now.Sub(*session.PausedAt).Seconds())
		if delta > 0 {
			session.PausedSeconds += delta
		}
		session.PausedAt = nil
	}

	elapsed := int(now.Sub(session.StartedAt).Seconds())
	focused := elapsed - session.PausedSeconds
	if focused < 0 {
		focused = 0
	}
	if focused > maxFocusedSeconds {
		focused = maxFocusedSeconds
	}

	// Accidental taps under 60s are recorded as abandoned so they don't skew streaks.
	if targetStatus == entities.FocusStatusCompleted && focused < minCompletedSeconds {
		targetStatus = entities.FocusStatusAbandoned
	}

	if req != nil && req.SwitchCount > 0 {
		session.SwitchCount = req.SwitchCount
	}
	session.Status = targetStatus
	session.EndedAt = &now
	session.FocusedSeconds = focused

	updated, err := s.focusRepo.Update(ctx, session)
	if err != nil {
		return nil, err
	}
	return toResponse(updated), nil
}

func (s *FocusService) loadOwned(ctx context.Context, sessionID string, userID string) (*entities.FocusSession, error) {
	if _, err := uuid.Parse(sessionID); err != nil {
		return nil, ErrInvalidID
	}
	if _, err := uuid.Parse(userID); err != nil {
		return nil, ErrInvalidID
	}
	session, err := s.focusRepo.GetByID(ctx, sessionID)
	if err != nil {
		if errors.Is(err, interfaces.ErrNotFound) {
			return nil, ErrSessionNotFound
		}
		return nil, err
	}
	if session.UserID != userID {
		return nil, ErrSessionForbidden
	}
	return session, nil
}

func toResponse(s *entities.FocusSession) *dtos.FocusSessionResponse {
	return &dtos.FocusSessionResponse{
		ID:             s.ID,
		UserID:         s.UserID,
		GoalID:         s.GoalID,
		TaskID:         s.TaskID,
		Title:          s.Title,
		Status:         s.Status,
		PlannedMinutes: s.PlannedMinutes,
		StartedAt:      s.StartedAt,
		EndedAt:        s.EndedAt,
		PausedAt:       s.PausedAt,
		FocusedSeconds: s.FocusedSeconds,
		PausedSeconds:  s.PausedSeconds,
		PauseCount:     s.PauseCount,
		SwitchCount:    s.SwitchCount,
	}
}
