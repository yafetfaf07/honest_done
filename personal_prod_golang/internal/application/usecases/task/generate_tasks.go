package usecases

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
)

// FixedTaskBatchSize is the number of tasks generated per call. For now the
// batch is fixed; once the LLM integration lands it will produce the batch
// contents and this becomes a fallback.
const FixedTaskBatchSize = 5

var (
	ErrGoalTargetDateMissing = errors.New("goal has no target date, cannot generate tasks")
	ErrGoalTargetDatePassed  = errors.New("goal target date has already passed")
	ErrNoRoomForTasks        = errors.New("not enough days left before the goal target date to schedule the tasks")
)

// TaskGenerator produces a batch of tasks for a goal. It depends on both repos
// because generation needs the goal's target date to clamp task end dates.
type TaskGenerator struct {
	taskRep     interfaces.ITaskRepo
	goalRep     interfaces.IGoalRepo
	questionRep interfaces.IQuestionRepo
}

func NewTaskGenerator(taskRep interfaces.ITaskRepo, goalRep interfaces.IGoalRepo, questionRep interfaces.IQuestionRepo) *TaskGenerator {
	return &TaskGenerator{
		taskRep:     taskRep,
		goalRep:     goalRep,
		questionRep: questionRep,
	}
}

// GenerateTasks creates a batch of tasks under a goal. Each task gets an end
// date spaced one day apart, and no end date may surpass the goal's target
// date. The batch is fixed at FixedTaskBatchSize for now; the LLM will fill
// in real titles later.
func (g *TaskGenerator) GenerateTasks(ctx context.Context, dto *dtos.GenerateTasksRequest, goalId string, userId string) (*[]dtos.GetTasks, error) {
	if goalId == "" {
		return nil, ErrGoalIdEmpty
	}
	if userId == "" {
		return nil, ErrUserIdEmpty
	}

	// The goal must exist and belong to the caller before anything is written.
	goal, err := g.goalRep.GetGoalById(ctx, goalId)
	if err != nil {
		if errors.Is(err, interfaces.ErrNotFound) {
			return nil, ErrGoalNotFound
		}
		return nil, err
	}
	if goal.UserId != userId {
		return nil, ErrGoalForbidden
	}
	if goal.TargetDate.IsZero() {
		return nil, ErrGoalTargetDateMissing
	}
	if goal.TargetDate.Before(time.Now()) {
		return nil, ErrGoalTargetDatePassed
	}

	// This mock keeps the batch fixed at five; request count is intentionally
	// ignored until generated batch sizing is part of the LLM contract.
	count := FixedTaskBatchSize

	// Spread the fixed batch over the requested (or next) day through the goal
	// deadline. Multiple tasks can share a day, but receive distinct time slots.
	start := dto.StartDate
	if start.IsZero() {
		start = today().AddDate(0, 0, 1)
	}
	start = truncateToDay(start)

	daysLeft := int(truncateToDay(goal.TargetDate).Sub(start).Hours()/24) + 1
	if daysLeft <= 0 {
		return nil, ErrNoRoomForTasks
	}

	mockTitles := []string{
		"Map the key milestones",
		"Study the core concepts",
		"Practice with a focused example",
		"Review and recall the main ideas",
		"Apply what you learned",
	}
	tasks := make([]*entities.Task, 0, count)
	for i := 0; i < count; i++ {
		dayOffset := i * daysLeft / count
		day := start.AddDate(0, 0, dayOffset)
		// Use distinct daily slots if the goal has fewer than five days left.
		scheduleTime := day.Add(9*time.Hour + time.Duration(i%5)*2*time.Hour)
		end := day.Add(24*time.Hour - time.Minute)
		if end.After(goal.TargetDate) {
			end = goal.TargetDate
		}
		tasks = append(tasks, &entities.Task{
			Title:        fmt.Sprintf("%s: %s", goal.Name, mockTitles[i%len(mockTitles)]),
			ScheduleTime: scheduleTime,
			EndDate:      end,
			GoalID:       goalId,
			Status:       dtos.TaskStatusPending,
		})
	}

	created, err := g.taskRep.CreateTasks(ctx, tasks)
	if err != nil {
		return nil, err
	}
	if err := g.seedMockQuestions(ctx, *created, goal); err != nil {
		// Avoid returning a failed generation while leaving tasks with no quiz.
		// DeleteById also removes any questions already created for each task.
		for _, task := range *created {
			_ = g.taskRep.DeleteById(ctx, task.ID)
		}
		return nil, fmt.Errorf("create mock quiz questions: %w", err)
	}

	responses := make([]dtos.GetTasks, 0, len(*created))
	for _, task := range *created {
		responses = append(responses, toTaskResponse(&task))
	}
	return &responses, nil
}

// seedMockQuestions simulates LLM quiz generation until a real provider is
// connected. Every generated task receives three multiple-choice questions.
func (g *TaskGenerator) seedMockQuestions(ctx context.Context, tasks []entities.Task, goal *entities.Goal) error {
	goalTopic := goal.Name
	if goal.Description != "" {
		goalTopic = goal.Description
	}
	for _, task := range tasks {
		questions := []entities.Question{
			{
				Text:   fmt.Sprintf("What is the best first step for making progress on %q?", goalTopic),
				TodoId: task.ID,
				Options: []entities.QuestionOption{
					{Text: "Break the goal into one small, actionable step", IsCorrect: true},
					{Text: "Wait until you have a completely free day", IsCorrect: false},
					{Text: "Skip planning and do several things at once", IsCorrect: false},
				},
			},
			{
				Text:   fmt.Sprintf("After working on %q, what is a useful way to check your understanding?", task.Title),
				TodoId: task.ID,
				Options: []entities.QuestionOption{
					{Text: "Recall the key idea in your own words", IsCorrect: true},
					{Text: "Reread without trying to remember anything", IsCorrect: false},
					{Text: "Move on without reviewing the result", IsCorrect: false},
				},
			},
			{
				Text:   fmt.Sprintf("If the next step toward %q feels difficult, what should you do?", goal.Name),
				TodoId: task.ID,
				Options: []entities.QuestionOption{
					{Text: "Make the step smaller and try a concrete example", IsCorrect: true},
					{Text: "Abandon the goal immediately", IsCorrect: false},
					{Text: "Repeat the same approach without checking it", IsCorrect: false},
				},
			},
		}
		for j := range questions {
			if _, err := g.questionRep.Create(ctx, &questions[j]); err != nil {
				return err
			}
		}
	}
	return nil
}

// today returns the current day truncated to midnight in the local zone.
func today() time.Time {
	return truncateToDay(time.Now())
}

// truncateToDay strips the clock component from a timestamp.
func truncateToDay(t time.Time) time.Time {
	return time.Date(t.Year(), t.Month(), t.Day(), 0, 0, 0, 0, t.Location())
}

// toTaskResponse maps a task entity to its API shape.
func toTaskResponse(task *entities.Task) dtos.GetTasks {
	var end *time.Time
	if !task.EndDate.IsZero() {
		e := task.EndDate
		end = &e
	}
	return dtos.GetTasks{
		Id:           task.ID,
		Title:        task.Title,
		ScheduleTime: task.ScheduleTime,
		CompleteTime: task.CompletedTime,
		EndDate:      end,
		Status:       task.Status,
		GoalId:       task.GoalID,
	}
}
