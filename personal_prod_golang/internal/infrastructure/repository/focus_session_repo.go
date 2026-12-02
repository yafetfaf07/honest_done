package repository

import (
	"context"
	"errors"
	"time"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
	dbmodels "github.com/yafetfaf07/personal_prod.git/internal/infrastructure/database/db_models"
	"gorm.io/gorm"
)

type focusSessionRepository struct {
	db *gorm.DB
}

func NewFocusSessionRepo(db *gorm.DB) *focusSessionRepository {
	return &focusSessionRepository{db: db}
}

func (r *focusSessionRepository) Create(ctx context.Context, session *entities.FocusSession) (*entities.FocusSession, error) {
	userID, err := uuid.Parse(session.UserID)
	if err != nil {
		return nil, err
	}

	var goalID *uuid.UUID
	if session.GoalID != nil && *session.GoalID != "" {
		parsed, err := uuid.Parse(*session.GoalID)
		if err != nil {
			return nil, err
		}
		goalID = &parsed
	}

	var taskID *uuid.UUID
	if session.TaskID != nil && *session.TaskID != "" {
		parsed, err := uuid.Parse(*session.TaskID)
		if err != nil {
			return nil, err
		}
		taskID = &parsed
	}

	row := dbmodels.FocusSessionDB{
		GormModel:      dbmodels.GormModel{ID: uuid.New()},
		UserID:         userID,
		GoalID:         goalID,
		TaskID:         taskID,
		Title:          session.Title,
		Status:         session.Status,
		PlannedMinutes: session.PlannedMinutes,
		StartedAt:      session.StartedAt,
		EndedAt:        session.EndedAt,
		PausedAt:       session.PausedAt,
		FocusedSeconds: session.FocusedSeconds,
		PausedSeconds:  session.PausedSeconds,
		PauseCount:     session.PauseCount,
		SwitchCount:    session.SwitchCount,
	}

	if err := r.db.WithContext(ctx).Create(&row).Error; err != nil {
		return nil, err
	}
	return toFocusEntity(&row), nil
}

func (r *focusSessionRepository) GetByID(ctx context.Context, sessionID string) (*entities.FocusSession, error) {
	id, err := uuid.Parse(sessionID)
	if err != nil {
		return nil, err
	}
	var row dbmodels.FocusSessionDB
	if err := r.db.WithContext(ctx).Where("id = ?", id).First(&row).Error; err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return nil, interfaces.ErrNotFound
		}
		return nil, err
	}
	return toFocusEntity(&row), nil
}

func (r *focusSessionRepository) GetActiveByUserID(ctx context.Context, userID string) (*entities.FocusSession, error) {
	uid, err := uuid.Parse(userID)
	if err != nil {
		return nil, err
	}
	var row dbmodels.FocusSessionDB
	err = r.db.WithContext(ctx).
		Where("user_id = ? AND status IN ?", uid, []string{entities.FocusStatusRunning, entities.FocusStatusPaused}).
		Order("started_at DESC").
		First(&row).Error
	if err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return nil, interfaces.ErrNotFound
		}
		return nil, err
	}
	return toFocusEntity(&row), nil
}

func (r *focusSessionRepository) Update(ctx context.Context, session *entities.FocusSession) (*entities.FocusSession, error) {
	id, err := uuid.Parse(session.ID)
	if err != nil {
		return nil, err
	}

	var row dbmodels.FocusSessionDB
	if err := r.db.WithContext(ctx).Where("id = ?", id).First(&row).Error; err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return nil, interfaces.ErrNotFound
		}
		return nil, err
	}

	row.Status = session.Status
	row.EndedAt = session.EndedAt
	row.PausedAt = session.PausedAt
	row.FocusedSeconds = session.FocusedSeconds
	row.PausedSeconds = session.PausedSeconds
	row.PauseCount = session.PauseCount
	row.SwitchCount = session.SwitchCount

	if err := r.db.WithContext(ctx).Save(&row).Error; err != nil {
		return nil, err
	}
	return toFocusEntity(&row), nil
}

func (r *focusSessionRepository) ListByUserAndRange(ctx context.Context, userID string, from time.Time, to time.Time) ([]entities.FocusSession, error) {
	uid, err := uuid.Parse(userID)
	if err != nil {
		return nil, err
	}
	var rows []dbmodels.FocusSessionDB
	err = r.db.WithContext(ctx).
		Where("user_id = ? AND started_at >= ? AND started_at < ?", uid, from, to).
		Order("started_at ASC").
		Find(&rows).Error
	if err != nil {
		return nil, err
	}
	out := make([]entities.FocusSession, 0, len(rows))
	for i := range rows {
		out = append(out, *toFocusEntity(&rows[i]))
	}
	return out, nil
}

func toFocusEntity(row *dbmodels.FocusSessionDB) *entities.FocusSession {
	var goalID *string
	if row.GoalID != nil {
		s := row.GoalID.String()
		goalID = &s
	}
	var taskID *string
	if row.TaskID != nil {
		s := row.TaskID.String()
		taskID = &s
	}
	return &entities.FocusSession{
		ID:             row.ID.String(),
		UserID:         row.UserID.String(),
		GoalID:         goalID,
		TaskID:         taskID,
		Title:          row.Title,
		Status:         row.Status,
		PlannedMinutes: row.PlannedMinutes,
		StartedAt:      row.StartedAt,
		EndedAt:        row.EndedAt,
		PausedAt:       row.PausedAt,
		FocusedSeconds: row.FocusedSeconds,
		PausedSeconds:  row.PausedSeconds,
		PauseCount:     row.PauseCount,
		SwitchCount:    row.SwitchCount,
	}
}
