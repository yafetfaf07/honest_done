package usecases

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	aiusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/ai"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
)

// FixedTaskBatchSize is the number of tasks generated per call.
const FixedTaskBatchSize = 5

var (
	ErrGoalTargetDateMissing = errors.New("goal has no target date, cannot generate tasks")
	ErrGoalTargetDatePassed  = errors.New("goal target date has already passed")
	ErrNoRoomForTasks        = errors.New("not enough days left before the goal target date to schedule the tasks")
	ErrInvalidAIPlan         = errors.New("the AI returned an unreadable study plan; please try again")
)

// AIChatClient is the narrow OpenRouter contract needed for task generation.
type AIChatClient interface {
	Chat(ctx context.Context, userID string, request aiusecase.ChatRequest) (*aiusecase.ChatResponse, error)
}

// TaskGenerator produces a batch of tasks and quizzes for a goal and persists
// them to Postgres.
type TaskGenerator struct {
	taskRep     interfaces.ITaskRepo
	goalRep     interfaces.IGoalRepo
	questionRep interfaces.IQuestionRepo
	aiClient    AIChatClient
	model       string
}

func NewTaskGenerator(taskRep interfaces.ITaskRepo, goalRep interfaces.IGoalRepo, questionRep interfaces.IQuestionRepo) *TaskGenerator {
	return &TaskGenerator{
		taskRep:     taskRep,
		goalRep:     goalRep,
		questionRep: questionRep,
		model:       aiusecase.DefaultTaskModel,
	}
}

// WithAI configures the OpenRouter chat client and model used to generate
// material-grounded tasks and quizzes.
func (g *TaskGenerator) WithAI(client AIChatClient, model string) *TaskGenerator {
	g.aiClient = client
	if strings.TrimSpace(model) != "" {
		g.model = strings.TrimSpace(model)
	}
	return g
}

type aiGeneratedPlan struct {
	Tasks []aiGeneratedTask `json:"tasks"`
}

type aiGeneratedTask struct {
	Title     string                `json:"title"`
	Questions []aiGeneratedQuestion `json:"questions"`
}

type aiGeneratedQuestion struct {
	Text    string              `json:"text"`
	Options []aiGeneratedOption `json:"options"`
}

type aiGeneratedOption struct {
	Text      string `json:"text"`
	IsCorrect bool   `json:"is_correct"`
}

// GenerateTasks creates a batch of tasks (and quizzes) under a goal and saves
// them to Postgres. When an AI client is configured, it calls the cheapest
// Chinese model via OpenRouter using the goal details and any extracted
// Markdown material.
func (g *TaskGenerator) GenerateTasks(ctx context.Context, dto *dtos.GenerateTasksRequest, goalId string, userId string) (*[]dtos.GetTasks, error) {
	if goalId == "" {
		return nil, ErrGoalIdEmpty
	}
	if userId == "" {
		return nil, ErrUserIdEmpty
	}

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
	if truncateToDay(goal.TargetDate).Before(today()) {
		return nil, ErrGoalTargetDatePassed
	}

	count := FixedTaskBatchSize
	start := dto.StartDate
	if start.IsZero() {
		start = today()
	}
	start = truncateToDay(start)

	daysLeft := int(truncateToDay(goal.TargetDate).Sub(start).Hours()/24) + 1
	if daysLeft <= 0 {
		return nil, ErrNoRoomForTasks
	}

	var plan *aiGeneratedPlan
	if g.aiClient != nil {
		plan, err = g.generatePlanWithAI(ctx, userId, goal, dto.MaterialMarkdown, count)
		if err != nil {
			return nil, err
		}
	}

	prefHour, prefMinute := parsePreferredTime(goal.PreferredTaskTime)

	tasks := make([]*entities.Task, 0, count)
	for i := 0; i < count; i++ {
		dayOffset := i * daysLeft / count
		day := start.AddDate(0, 0, dayOffset)
		// If multiple tasks land on the same day, space them by 1 minute so
		// the (goal_id, schedule_time) unique index is never violated.
		scheduleTime := day.Add(time.Duration(prefHour)*time.Hour + time.Duration(prefMinute+i)*time.Minute)
		end := day.Add(24*time.Hour - time.Minute)
		if end.After(goal.TargetDate) {
			end = goal.TargetDate
		}

		title := fmt.Sprintf("%s: Step %d", goal.Name, i+1)
		if plan != nil && i < len(plan.Tasks) && strings.TrimSpace(plan.Tasks[i].Title) != "" {
			title = strings.TrimSpace(plan.Tasks[i].Title)
		}

		tasks = append(tasks, &entities.Task{
			Title:        title,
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

	if plan != nil {
		err = g.saveAIQuestions(ctx, *created, plan)
	} else {
		err = g.seedMockQuestions(ctx, *created, goal)
	}
	if err != nil {
		for _, task := range *created {
			_ = g.taskRep.DeleteById(ctx, task.ID)
		}
		return nil, fmt.Errorf("create quiz questions: %w", err)
	}

	responses := make([]dtos.GetTasks, 0, len(*created))
	for _, task := range *created {
		responses = append(responses, toTaskResponse(&task))
	}
	return &responses, nil
}

func (g *TaskGenerator) generatePlanWithAI(
	ctx context.Context,
	userID string,
	goal *entities.Goal,
	materialMarkdown string,
	count int,
) (*aiGeneratedPlan, error) {
	coachRule := coachPromptRule(goal.CoachType)
	systemPrompt := fmt.Sprintf(
		`You are a concise study-plan generator. Return ONLY valid JSON (no markdown fences, no commentary) matching:
{"tasks":[{"title":"short actionable task","questions":[{"text":"question testing understanding","options":[{"text":"option A","is_correct":true},{"text":"option B","is_correct":false},{"text":"option C","is_correct":false}]}]}]}
Rules:
- Generate exactly %d progressive tasks.
- Each task must have 3 multiple-choice questions with 3 options each and exactly 1 correct option.
- Ground tasks and quizzes directly in the provided study material when present.
- Coach difficulty & style: %s`,
		count,
		coachRule,
	)

	var userPrompt strings.Builder
	userPrompt.WriteString("Goal: ")
	userPrompt.WriteString(goal.Name)
	if strings.TrimSpace(goal.Description) != "" {
		userPrompt.WriteString("\nDescription: ")
		userPrompt.WriteString(strings.TrimSpace(goal.Description))
	}
	if strings.TrimSpace(materialMarkdown) != "" {
		userPrompt.WriteString("\n\nStudy Material (Markdown):\n")
		userPrompt.WriteString(strings.TrimSpace(materialMarkdown))
	}

	resp, err := g.aiClient.Chat(ctx, userID, aiusecase.ChatRequest{
		Model: g.model,
		Messages: []aiusecase.ChatMessage{
			{Role: "system", Content: systemPrompt},
			{Role: "user", Content: userPrompt.String()},
		},
		MaxTokens: 2800,
	})
	if err != nil {
		return nil, err
	}

	return parseAIPlan(resp.Content)
}

func parseAIPlan(raw string) (*aiGeneratedPlan, error) {
	cleaned := strings.TrimSpace(raw)
	if strings.HasPrefix(cleaned, "```") {
		if idx := strings.Index(cleaned, "\n"); idx >= 0 {
			cleaned = cleaned[idx+1:]
		}
		cleaned = strings.TrimSuffix(strings.TrimSpace(cleaned), "```")
		cleaned = strings.TrimSpace(cleaned)
	}
	start := strings.IndexByte(cleaned, '{')
	end := strings.LastIndexByte(cleaned, '}')
	if start >= 0 && end > start {
		cleaned = cleaned[start : end+1]
	}

	var plan aiGeneratedPlan
	if err := json.Unmarshal([]byte(cleaned), &plan); err != nil {
		return nil, ErrInvalidAIPlan
	}
	if len(plan.Tasks) == 0 {
		return nil, ErrInvalidAIPlan
	}
	return &plan, nil
}

func (g *TaskGenerator) saveAIQuestions(ctx context.Context, tasks []entities.Task, plan *aiGeneratedPlan) error {
	for i, task := range tasks {
		if i >= len(plan.Tasks) {
			break
		}
		for _, q := range plan.Tasks[i].Questions {
			qText := strings.TrimSpace(q.Text)
			if qText == "" || len(q.Options) < 2 {
				continue
			}
			opts := make([]entities.QuestionOption, 0, len(q.Options))
			hasCorrect := false
			for _, opt := range q.Options {
				optText := strings.TrimSpace(opt.Text)
				if optText == "" {
					continue
				}
				if opt.IsCorrect {
					hasCorrect = true
				}
				opts = append(opts, entities.QuestionOption{
					Text:      optText,
					IsCorrect: opt.IsCorrect,
				})
			}
			if len(opts) < 2 {
				continue
			}
			if !hasCorrect {
				opts[0].IsCorrect = true
			}
			entity := entities.Question{
				Text:    qText,
				TodoId:  task.ID,
				Options: opts,
			}
			if _, err := g.questionRep.Create(ctx, &entity); err != nil {
				return err
			}
		}
	}
	return nil
}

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

func parsePreferredTime(raw string) (hour int, minute int) {
	parts := strings.Split(strings.TrimSpace(raw), ":")
	if len(parts) != 2 {
		return 18, 0
	}
	var h, m int
	if _, err := fmt.Sscanf(parts[0], "%d", &h); err != nil || h < 0 || h > 23 {
		return 18, 0
	}
	if _, err := fmt.Sscanf(parts[1], "%d", &m); err != nil || m < 0 || m > 59 {
		return 18, 0
	}
	return h, m
}

func coachPromptRule(coachType string) string {
	switch entities.NormalizeCoach(coachType) {
	case entities.CoachSunny:
		return "Friendly & low-pressure (Sunny). Keep questions approachable, foundational, and encouraging with clear conceptual recall."
	case entities.CoachGrind:
		return "Strict & relentless (Grind). Make questions challenging, edge-case focused, and require deep applied mastery with plausible distractors."
	default:
		return "Balanced & steady pressure (Spark). Mix solid conceptual checks with practical application questions of moderate difficulty."
	}
}

func today() time.Time {
	return truncateToDay(time.Now())
}

func truncateToDay(t time.Time) time.Time {
	return time.Date(t.Year(), t.Month(), t.Day(), 0, 0, 0, 0, t.Location())
}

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
