package interfaces

import "context"

type IUserCoachRepo interface {
	UpdateCoachType(ctx context.Context, userID string, coachType string) error
}
