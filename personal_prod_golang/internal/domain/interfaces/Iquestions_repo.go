package interfaces

import (
	"context"

	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
)

type IQuestionRepo interface {
	Create(ctx context.Context, question *entities.Question) (*entities.Question, error)
	GetAllQuestions(ctx context.Context, taskId string) (*[]entities.Question, error)
	// CountByTaskId returns how many questions are attached to a task.
	CountByTaskId(ctx context.Context, taskId string) (int64, error)
	// CountAnsweredByTaskId returns how many questions on a task have at
	// least one recorded answer.
	CountAnsweredByTaskId(ctx context.Context, taskId string) (int64, error)
	// CountCorrectAnsweredByTaskId returns how many questions on a task were
	// answered with a correct option.
	CountCorrectAnsweredByTaskId(ctx context.Context, taskId string) (int64, error)
	// GetUserQuizAnalytics summarizes answered/correct questions and tasks
	// whose quiz score is below 50% (needs more work).
	GetUserQuizAnalytics(ctx context.Context, userId string) (entities.QuizAnalytics, error)
	// RecordAnswer stores the user's chosen option for a question. Re-answering
	// replaces the previous choice.
	RecordAnswer(ctx context.Context, questionId string, optionId string) error
	// GetUserIdByQuestionId resolves the owning user through question -> task
	// -> goal -> user, so answers can be authorised.
	GetUserIdByQuestionId(ctx context.Context, questionId string) (string, error)
}
