package repository

import (
	"context"
	"errors"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
	dbmodels "github.com/yafetfaf07/personal_prod.git/internal/infrastructure/database/db_models"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"
)

type questionRepository struct {
	db *gorm.DB
}

func NewQuestionRepo(db *gorm.DB) *questionRepository {
	return &questionRepository{db: db}
}

func (q *questionRepository) Create(ctx context.Context, question *entities.Question) (*entities.Question, error) {
	// Was uuid.MustParse, which panics and takes the process down on a bad id.
	todoId, err := uuid.Parse(question.TodoId)
	if err != nil {
		return nil, err
	}

	question_db := dbmodels.QuestionDB{
		Text:   question.Text,
		TodoId: todoId,
	}
	question_db.ID = uuid.New()

	if len(question.Options) > 0 {
		question_db.QuestionOptions = make([]dbmodels.QuestionOptionDB, 0, len(question.Options))
		for _, option := range question.Options {
			option_db := dbmodels.QuestionOptionDB{
				Text:       option.Text,
				QuestionID: question_db.ID,
				IsCorrect:  option.IsCorrect,
			}
			option_db.ID = uuid.New()
			question_db.QuestionOptions = append(question_db.QuestionOptions, option_db)
		}
	}

	// Insert question and options with associations omitted so GORM never tries
	// to upsert zero-value belongsTo structs (TodoTaskDB / QuestionDB), which
	// causes foreign key constraint violations.
	err = q.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		if err := tx.Omit(clause.Associations).Create(&question_db).Error; err != nil {
			return err
		}
		if len(question_db.QuestionOptions) > 0 {
			if err := tx.Omit(clause.Associations).Create(&question_db.QuestionOptions).Error; err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		return nil, err
	}

	created := &entities.Question{
		Text:    question_db.Text,
		ID:      question_db.ID.String(),
		TodoId:  question_db.TodoId.String(),
		Options: mapOptions(question_db.QuestionOptions),
	}
	return created, nil
}

func (q *questionRepository) GetAllQuestions(ctx context.Context, todoId string) (*[]entities.Question, error) {
	var questions []dbmodels.QuestionDB
	// Options have to be preloaded: without this the response never carried
	// them, so no client could render a quiz.
	if err := q.db.WithContext(ctx).
		Preload("QuestionOptions").
		Where("todo_id = ?", todoId).
		Find(&questions).Error; err != nil {
		return nil, err
	}

	questionEntities := make([]entities.Question, len(questions))
	for i, question := range questions {
		questionEntities[i].Text = question.Text
		questionEntities[i].ID = question.ID.String()
		questionEntities[i].TodoId = question.TodoId.String()
		questionEntities[i].Options = mapOptions(question.QuestionOptions)
	}
	return &questionEntities, nil
}

func mapOptions(options []dbmodels.QuestionOptionDB) []entities.QuestionOption {
	mapped := make([]entities.QuestionOption, 0, len(options))
	for _, option := range options {
		mapped = append(mapped, entities.QuestionOption{
			ID:        option.ID.String(),
			Text:      option.Text,
			IsCorrect: option.IsCorrect,
		})
	}
	return mapped
}

// CountByTaskId returns how many questions are attached to a task.
func (q *questionRepository) CountByTaskId(ctx context.Context, taskId string) (int64, error) {
	todoId, err := uuid.Parse(taskId)
	if err != nil {
		return 0, err
	}
	var count int64
	if err := q.db.WithContext(ctx).
		Model(&dbmodels.QuestionDB{}).
		Where("todo_id = ?", todoId).
		Count(&count).Error; err != nil {
		return 0, err
	}
	return count, nil
}

// CountAnsweredByTaskId returns how many questions on a task have at least one
// recorded answer in selected_question_options.
func (q *questionRepository) CountAnsweredByTaskId(ctx context.Context, taskId string) (int64, error) {
	todoId, err := uuid.Parse(taskId)
	if err != nil {
		return 0, err
	}
	var count int64
	err = q.db.WithContext(ctx).
		Model(&dbmodels.SelectedQuestionOptionDB{}).
		Joins("JOIN question_dbs ON question_dbs.id = selected_question_options.question_id").
		Where("question_dbs.todo_id = ?", todoId).
		Count(&count).Error
	if err != nil {
		return 0, err
	}
	return count, nil
}

// CountCorrectAnsweredByTaskId returns how many questions on a task currently
// have a selected option marked is_correct = true.
func (q *questionRepository) CountCorrectAnsweredByTaskId(ctx context.Context, taskId string) (int64, error) {
	todoId, err := uuid.Parse(taskId)
	if err != nil {
		return 0, err
	}
	var count int64
	err = q.db.WithContext(ctx).
		Model(&dbmodels.SelectedQuestionOptionDB{}).
		Joins("JOIN question_dbs ON question_dbs.id = selected_question_options.question_id").
		Joins("JOIN question_options ON question_options.id = selected_question_options.option_id").
		Where("question_dbs.todo_id = ? AND question_options.is_correct = ?", todoId, true).
		Count(&count).Error
	if err != nil {
		return 0, err
	}
	return count, nil
}

// GetUserQuizAnalytics computes overall quiz accuracy and how many tasks
// currently have a completed quiz attempt scoring under 50%.
func (q *questionRepository) GetUserQuizAnalytics(ctx context.Context, userId string) (entities.QuizAnalytics, error) {
	uid, err := uuid.Parse(userId)
	if err != nil {
		return entities.QuizAnalytics{}, err
	}

	type taskQuizRow struct {
		TodoID   uuid.UUID
		Total    int
		Answered int
		Correct  int
	}
	var rows []taskQuizRow
	err = q.db.WithContext(ctx).
		Table("question_dbs").
		Select(`
			question_dbs.todo_id AS todo_id,
			COUNT(DISTINCT question_dbs.id) AS total,
			COUNT(DISTINCT selected_question_options.question_id) AS answered,
			COUNT(DISTINCT CASE WHEN question_options.is_correct = true THEN selected_question_options.question_id END) AS correct
		`).
		Joins("JOIN todo_task_dbs ON todo_task_dbs.id = question_dbs.todo_id AND todo_task_dbs.deleted_at IS NULL").
		Joins("JOIN goals ON goals.id = todo_task_dbs.goal_id AND goals.deleted_at IS NULL").
		Joins("LEFT JOIN selected_question_options ON selected_question_options.question_id = question_dbs.id AND selected_question_options.deleted_at IS NULL").
		Joins("LEFT JOIN question_options ON question_options.id = selected_question_options.option_id AND question_options.deleted_at IS NULL").
		Where("goals.user_id = ? AND question_dbs.deleted_at IS NULL", uid).
		Group("question_dbs.todo_id").
		Scan(&rows).Error
	if err != nil {
		return entities.QuizAnalytics{}, err
	}

	var out entities.QuizAnalytics
	for _, r := range rows {
		out.AnsweredQuestions += r.Answered
		out.CorrectQuestions += r.Correct
		if r.Total > 0 && r.Answered >= r.Total && r.Correct*2 < r.Total {
			out.NeedsReviewTasks++
		}
	}
	return out, nil
}

// RecordAnswer stores the user's chosen option for a question. Re-answering
// replaces the previous choice so the answered count stays accurate.
func (q *questionRepository) RecordAnswer(ctx context.Context, questionId string, optionId string) error {
	qId, err := uuid.Parse(questionId)
	if err != nil {
		return err
	}
	oId, err := uuid.Parse(optionId)
	if err != nil {
		return err
	}

	return q.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		// The option must belong to the question it is being answered with.
		var option dbmodels.QuestionOptionDB
		if err := tx.Where("id = ? AND question_id = ?", oId, qId).
			First(&option).Error; err != nil {
			if errors.Is(err, gorm.ErrRecordNotFound) {
				return interfaces.ErrOptionNotInQuestion
			}
			return err
		}

		// Replace any previous answer for this question.
		if err := tx.Where("question_id = ?", qId).
			Delete(&dbmodels.SelectedQuestionOptionDB{}).Error; err != nil {
			return err
		}

		answer := dbmodels.SelectedQuestionOptionDB{
			QuestionID: qId,
			OptionID:   oId,
		}
		answer.ID = uuid.New()
		return tx.Create(&answer).Error
	})
}

// GetUserIdByQuestionId resolves the owning user through question -> task ->
// goal -> user, so answers can be authorised.
func (q *questionRepository) GetUserIdByQuestionId(ctx context.Context, questionId string) (string, error) {
	var userId string
	err := q.db.WithContext(ctx).
		Model(&dbmodels.QuestionDB{}).
		Select("goals.user_id").
		Joins("JOIN todo_task_dbs ON todo_task_dbs.id = question_dbs.todo_id").
		Joins("JOIN goals ON goals.id = todo_task_dbs.goal_id").
		Where("question_dbs.id = ?", questionId).
		Scan(&userId).Error
	if err != nil {
		return "", err
	}
	if userId == "" {
		return "", interfaces.ErrNotFound
	}
	return userId, nil
}
