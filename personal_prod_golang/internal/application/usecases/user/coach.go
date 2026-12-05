package usecases

import (
	"context"
	"errors"

	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
)

var ErrInvalidCoachType = errors.New("coach_type must be sunny, spark, or grind")

// UpdateCoach updates the user's global coach preference. Existing goals keep
// the coach that was active when they were created; only new goals adopt the
// updated coach.
func (u *UserService) UpdateCoach(ctx context.Context, userID string, coachType string) (string, error) {
	if userID == "" {
		return "", errors.New("user id shouldn't be empty")
	}
	if !entities.IsValidCoach(coachType) {
		return "", ErrInvalidCoachType
	}
	normalized := entities.NormalizeCoach(coachType)
	if u.coachRepo == nil {
		return normalized, nil
	}
	if err := u.coachRepo.UpdateCoachType(ctx, userID, normalized); err != nil {
		return "", err
	}
	return normalized, nil
}
