package usecases

import (
	"context"
	"errors"

	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
)

var (
	ErrQuestionIdEmpty   = errors.New("question id shouldn't be empty")
	ErrOptionIdEmpty     = errors.New("option id shouldn't be empty")
	ErrQuestionForbidden = errors.New("question does not belong to this user")
	ErrQuestionNotFound  = errors.New("question not found")
	ErrOptionNotFound    = errors.New("option not found")
	ErrUserIdEmpty       = errors.New("user id shouldn't be empty")
	// Re-declared here so the question package can authorise against the task
	// without importing the task usecase package (which would cycle, since the
	// task package may later need question types).
	ErrTaskIdEmpty   = errors.New("task id shouldn't be empty")
	ErrTaskForbidden = errors.New("task does not belong to this user")
)

// AnswerService records a user's answer to a question and, once every question
// on the task has been answered, marks the task complete.
type AnswerService struct {
	questionRep interfaces.IQuestionRepo
	taskRep     interfaces.ITaskRepo
}

func NewAnswerService(questionRep interfaces.IQuestionRepo, taskRep interfaces.ITaskRepo) *AnswerService {
	return &AnswerService{
		questionRep: questionRep,
		taskRep:     taskRep,
	}
}

// AnswerQuestion stores the chosen option for a question on the given task.
// When the answer was the last unanswered question on the task, the task is
// flipped to completed — the quiz is the completion gate, so no separate
// "complete" call is needed.
func (a *AnswerService) AnswerQuestion(ctx context.Context, taskId string, questionId string, optionId string, userId string) (*dtos.AnswerResponse, error) {
	if taskId == "" {
		return nil, ErrTaskIdEmpty
	}
	if questionId == "" {
		return nil, ErrQuestionIdEmpty
	}
	if optionId == "" {
		return nil, ErrOptionIdEmpty
	}
	if userId == "" {
		return nil, ErrUserIdEmpty
	}

	// Both the task and the question must belong to the caller.
	taskOwner, err := a.taskRep.GetUserIdByTaskId(ctx, taskId)
	if err != nil {
		return nil, err
	}
	if taskOwner != userId {
		return nil, ErrTaskForbidden
	}
	questions, err := a.questionRep.GetAllQuestions(ctx, taskId)
	if err != nil {
		return nil, err
	}
	questionBelongsToTask := false
	for _, question := range *questions {
		if question.ID == questionId {
			questionBelongsToTask = true
			break
		}
	}
	if !questionBelongsToTask {
		return nil, ErrQuestionNotFound
	}
	questionOwner, err := a.questionRep.GetUserIdByQuestionId(ctx, questionId)
	if err != nil {
		if errors.Is(err, interfaces.ErrNotFound) {
			return nil, ErrQuestionNotFound
		}
		return nil, err
	}
	if questionOwner != userId {
		return nil, ErrQuestionForbidden
	}

	if err := a.questionRep.RecordAnswer(ctx, questionId, optionId); err != nil {
		if errors.Is(err, interfaces.ErrOptionNotInQuestion) {
			return nil, ErrOptionNotFound
		}
		return nil, err
	}

	total, err := a.questionRep.CountByTaskId(ctx, taskId)
	if err != nil {
		return nil, err
	}
	answered, err := a.questionRep.CountAnsweredByTaskId(ctx, taskId)
	if err != nil {
		return nil, err
	}

	// Only flip to completed when every question has an answer. A task with
	// zero questions is never auto-completed by answering.
	taskCompleted := total > 0 && answered >= total
	if taskCompleted {
		if _, err := a.taskRep.UpdateTaskStatus(ctx, taskId, dtos.TaskStatusCompleted); err != nil {
			return nil, err
		}
	}

	return &dtos.AnswerResponse{
		TaskId:        taskId,
		QuestionId:    questionId,
		AnsweredCount: answered,
		TotalCount:    total,
		TaskCompleted: taskCompleted,
	}, nil
}
