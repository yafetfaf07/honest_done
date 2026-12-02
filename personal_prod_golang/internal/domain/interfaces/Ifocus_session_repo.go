package interfaces

import (
	"context"
	"time"

	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
)

type IFocusSessionRepo interface {
	Create(ctx context.Context, session *entities.FocusSession) (*entities.FocusSession, error)
	GetByID(ctx context.Context, sessionID string) (*entities.FocusSession, error)
	GetActiveByUserID(ctx context.Context, userID string) (*entities.FocusSession, error)
	Update(ctx context.Context, session *entities.FocusSession) (*entities.FocusSession, error)
	ListByUserAndRange(ctx context.Context, userID string, from time.Time, to time.Time) ([]entities.FocusSession, error)
}
