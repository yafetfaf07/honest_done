package usecases

import (
	"context"
	"errors"
	"fmt"
	"regexp"
	"strings"

	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
)

var (
	ErrGoalNotFound    = errors.New("goal not found")
	hhmmPattern        = regexp.MustCompile(`^([01]\d|2[0-3]):([0-5]\d)$`)
)

type GoalService struct {
	goalRep interfaces.IGoalRepo
	userRep interfaces.IUserRepo
}

func NewGoalService(goalRep interfaces.IGoalRepo) *GoalService {
	return &GoalService{goalRep: goalRep}
}

func (g *GoalService) WithUserRepo(userRep interfaces.IUserRepo) *GoalService {
	g.userRep = userRep
	return g
}

func normalizePreferredTime(raw string) string {
	cleaned := strings.TrimSpace(raw)
	if hhmmPattern.MatchString(cleaned) {
		return cleaned
	}
	return "18:00"
}

func (g *GoalService) CreateGoal(ctx context.Context, dto *dtos.CreateGoalRequest, userId string) (*dtos.GetGoal, error) {
	// Snapshot the user's current global coach onto the new goal so future
	// coach changes only affect newly created goals.
	coachType := entities.CoachSpark
	if g.userRep != nil {
		if user, err := g.userRep.FindById(ctx, userId); err == nil && user != nil {
			coachType = entities.NormalizeCoach(user.CoachType)
		}
	}

	goalEntity := &entities.Goal{
		Name:              strings.TrimSpace(dto.Name),
		Description:       strings.TrimSpace(dto.Description),
		TargetDate:        dto.TargetDate,
		UserId:            userId,
		CoachType:         coachType,
		PreferredTaskTime: normalizePreferredTime(dto.PreferredTaskTime),
	}
	goal, err := g.goalRep.Create(ctx, goalEntity)
	if err != nil {
		return nil, err
	}
	return &dtos.GetGoal{
		Id:                goal.ID,
		Name:              goal.Name,
		Description:       goal.Description,
		TargetDate:        goal.TargetDate,
		CoachType:         goal.CoachType,
		PreferredTaskTime: goal.PreferredTaskTime,
	}, nil
}

func (g *GoalService) UpdateGoal(ctx context.Context, goalId string, dto *dtos.UpdateGoalRequest, userId string) (*dtos.GetGoal, error) {
	if goalId == "" {
		return nil, ErrGoalIdEmpty
	}
	owner, err := g.goalRep.GetUserIdByGoalId(ctx, goalId)
	if err != nil {
		if errors.Is(err, interfaces.ErrNotFound) {
			return nil, ErrGoalNotFound
		}
		return nil, err
	}
	if owner != userId {
		return nil, ErrGoalForbidden
	}

	name := strings.TrimSpace(dto.Name)
	if name == "" {
		return nil, fmt.Errorf("goal name is required")
	}

	updated, err := g.goalRep.Update(ctx, &entities.Goal{
		ID:                goalId,
		Name:              name,
		Description:       strings.TrimSpace(dto.Description),
		TargetDate:        dto.TargetDate,
		PreferredTaskTime: normalizePreferredTime(dto.PreferredTaskTime),
	})
	if err != nil {
		return nil, err
	}

	counts, err := g.goalRep.GetTaskCountsByGoalIds(ctx, []string{updated.ID})
	if err != nil {
		return nil, err
	}
	var total, completed int
	if len(counts) > 0 {
		total = counts[0].Total
		completed = counts[0].Completed
	}

	return &dtos.GetGoal{
		Id:                 updated.ID,
		Name:               updated.Name,
		Description:        updated.Description,
		TargetDate:         updated.TargetDate,
		CoachType:          updated.CoachType,
		PreferredTaskTime:  updated.PreferredTaskTime,
		Progress:           ProgressFromTasks(completed, total),
		TaskCount:          total,
		CompletedTaskCount: completed,
	}, nil
}
