package repository

import (
	"context"
	"errors"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	usecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/task"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
	dbmodels "github.com/yafetfaf07/personal_prod.git/internal/infrastructure/database/db_models"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"
)

type taskRepository struct {
	db *gorm.DB
}

const layout = time.RFC3339

// factory pattern

func NewTaskRepo(db *gorm.DB) *taskRepository {
	return &taskRepository{
		db: db,
	}
}

// findTaskByScheduleTime checks for a slot clash within a single goal. The
// check is scoped to the goal on purpose: a global check would mean one user's
// 09:00 task blocks every other user from booking 09:00. GORM excludes
// soft-deleted rows from the count, so a deleted task frees its slot.
func (t *taskRepository) findTaskByScheduleTime(ctx context.Context, goalID uuid.UUID, scheduleTime time.Time) bool {
	var count int64
	// Convert to UTC for comparison
	scheduleTimeUTC := scheduleTime.UTC()
	err := t.db.WithContext(ctx).Model(&dbmodels.TodoTaskDB{}).
		Where("goal_id = ? AND schedule_time = ?", goalID, scheduleTimeUTC).
		Count(&count).Error
	if err != nil {
		return false
	}
	return count > 0
}

// isScheduleTimeConflict reports a collision on the goal/schedule unique
// index. Primary-key violations and other unique constraints are not schedule
// conflicts and must not be returned as HTTP 409.
func isScheduleTimeConflict(err error) bool {
	if err == nil {
		return false
	}
	var pgErr *pgconn.PgError
	if errors.As(err, &pgErr) {
		return pgErr.Code == "23505" && pgErr.ConstraintName == "idx_goal_schedule"
	}
	// Handle translated error messages for drivers that do not expose PgError.
	message := err.Error()
	return strings.Contains(message, "idx_goal_schedule") &&
		(strings.Contains(message, "duplicate key") || strings.Contains(message, "unique constraint"))
}

func (t *taskRepository) CreateTask(ctx context.Context, task *entities.Task) (*entities.Task, error) {

	goal_id, err := uuid.Parse(task.GoalID)
	if err != nil {
		return nil, err
	}

	if t.findTaskByScheduleTime(ctx, goal_id, task.ScheduleTime) {
		return nil, usecase.ErrScheduleTimeConflict
	}

	// Normalize schedule time to UTC to avoid timezone issues
	scheduleTimeUTC := task.ScheduleTime.UTC()
	completedTimeUTC := task.CompletedTime.UTC()

	task_db := dbmodels.TodoTaskDB{
		Title:         task.Title,
		ScheduleTime:  scheduleTimeUTC,
		CompletedTime: completedTimeUTC,
		GoalID:        goal_id,
		Status:        task.Status,
	}
	if !task.EndDate.IsZero() {
		end := task.EndDate.UTC()
		task_db.EndDate = &end
	}
	task_db.ID = uuid.New()
	err = t.db.WithContext(ctx).Create(&task_db).Error

	if err != nil {
		// The pre-insert clash check and this insert are not atomic, so two
		// concurrent requests for the same slot can both pass the check and one
		// loses on the unique index. Surface that as the same conflict error
		// rather than a 500.
		if isScheduleTimeConflict(err) {
			return nil, usecase.ErrScheduleTimeConflict
		}
		return nil, err
	}
	task_entity := &entities.Task{
		ID:            task_db.ID.String(),
		Title:         task_db.Title,
		ScheduleTime:  scheduleTimeUTC,
		CompletedTime: completedTimeUTC,
		EndDate:       endDateValue(task_db.EndDate),
		Status:        task_db.Status,
		GoalID:        task.GoalID,
	}

	return task_entity, nil
}

// CreateTasks inserts a batch of tasks in a single transaction. All rows are
// created or none are: a partial batch would leave the goal in a state the
// client cannot reason about.
func (t *taskRepository) CreateTasks(ctx context.Context, tasks []*entities.Task) (*[]entities.Task, error) {
	if len(tasks) == 0 {
		return nil, nil
	}

	goalID, err := uuid.Parse(tasks[0].GoalID)
	if err != nil {
		return nil, err
	}

	rows := make([]dbmodels.TodoTaskDB, 0, len(tasks))
	for _, task := range tasks {
		rowGoalID, err := uuid.Parse(task.GoalID)
		if err != nil {
			return nil, err
		}
		if rowGoalID != goalID {
			return nil, errors.New("all tasks in a batch must belong to the same goal")
		}
		row := dbmodels.TodoTaskDB{
			Title:        task.Title,
			ScheduleTime: task.ScheduleTime.UTC(),
			GoalID:       goalID,
			Status:       task.Status,
		}
		// GormModel.ID is a UUID primary key with no database-side default.
		// Give every batch row a distinct UUID before inserting.
		row.ID = uuid.New()
		if !task.EndDate.IsZero() {
			end := task.EndDate.UTC()
			row.EndDate = &end
		}
		rows = append(rows, row)
	}

	created := make([]entities.Task, 0, len(rows))
	err = t.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		// Omit belongsTo associations so GORM does not try to upsert a zero-value GoalDB.
		if err := tx.Omit(clause.Associations).Create(&rows).Error; err != nil {
			if isScheduleTimeConflict(err) {
				return usecase.ErrScheduleTimeConflict
			}
			return err
		}
		for _, row := range rows {
			created = append(created, entities.Task{
				ID:           row.ID.String(),
				Title:        row.Title,
				ScheduleTime: row.ScheduleTime.UTC(),
				EndDate:      endDateValue(row.EndDate),
				Status:       row.Status,
				GoalID:       row.GoalID.String(),
			})
		}
		return nil
	})
	if err != nil {
		return nil, err
	}

	return &created, nil
}

// endDateValue dereferences an optional end date into the entity's value type,
// returning the zero time when absent.
func endDateValue(end *time.Time) time.Time {
	if end == nil {
		return time.Time{}
	}
	return *end
}

func (t *taskRepository) GetTaskByUserId(ctx context.Context, userId string) (*[]entities.Task, error) {
	var tasks []dbmodels.TodoTaskDB
	// Tasks do not carry a user id. Ownership is reached through the parent
	// goal, so filter on goals.user_id rather than todo_task_dbs.goal_id.
	err := t.db.WithContext(ctx).
		Joins("JOIN goals ON goals.id = todo_task_dbs.goal_id").
		Where("goals.user_id = ?", userId).
		Find(&tasks).Error
	if err != nil {
		return nil, err
	}

	type taskQuizAgg struct {
		TodoID   uuid.UUID
		Total    int
		Answered int
		Correct  int
	}
	quizByTask := make(map[string]taskQuizAgg, len(tasks))
	if len(tasks) > 0 {
		taskIDs := make([]uuid.UUID, 0, len(tasks))
		for _, task := range tasks {
			taskIDs = append(taskIDs, task.ID)
		}
		var rows []taskQuizAgg
		if qErr := t.db.WithContext(ctx).
			Table("question_dbs").
			Select(`
				question_dbs.todo_id AS todo_id,
				COUNT(DISTINCT question_dbs.id) AS total,
				COUNT(DISTINCT selected_question_options.question_id) AS answered,
				COUNT(DISTINCT CASE WHEN question_options.is_correct = true THEN selected_question_options.question_id END) AS correct
			`).
			Joins("LEFT JOIN selected_question_options ON selected_question_options.question_id = question_dbs.id AND selected_question_options.deleted_at IS NULL").
			Joins("LEFT JOIN question_options ON question_options.id = selected_question_options.option_id AND question_options.deleted_at IS NULL").
			Where("question_dbs.todo_id IN ? AND question_dbs.deleted_at IS NULL", taskIDs).
			Group("question_dbs.todo_id").
			Scan(&rows).Error; qErr == nil {
			for _, r := range rows {
				quizByTask[r.TodoID.String()] = r
			}
		}
	}

	tasksEntity := make([]entities.Task, 0, len(tasks))
	for _, task := range tasks {
		id := task.ID.String()
		agg := quizByTask[id]
		tasksEntity = append(tasksEntity, entities.Task{
			ID:            id,
			Title:         task.Title,
			ScheduleTime:  task.ScheduleTime.UTC(),
			CompletedTime: task.CompletedTime.UTC(),
			EndDate:       endDateValue(task.EndDate),
			Status:        task.Status,
			GoalID:        task.GoalID.String(),
			QuizTotal:     agg.Total,
			QuizAnswered:  agg.Answered,
			QuizCorrect:   agg.Correct,
		})
	}
	return &tasksEntity, nil
}

func (t *taskRepository) FindTasksWithin5Minutes(ctx context.Context) (*[]entities.Task, error) {
	// Use UTC for all time comparisons
	now := time.Now().In(time.FixedZone("UTC+3", 3*60*60))

	fiveMinutesLater := now.Add(5 * time.Minute)

	var tasks []dbmodels.TodoTaskDB
	err := t.db.WithContext(ctx).
		Where("schedule_time > ? AND schedule_time <= ?", now, fiveMinutesLater).
		Where("status != ?", "completed").
		Find(&tasks).Error

	if err != nil {
		return nil, err
	}

	tasksEntity := make([]entities.Task, 0, len(tasks))
	for _, task := range tasks {
		tasksEntity = append(tasksEntity, entities.Task{
			ID:            task.ID.String(),
			Title:         task.Title,
			ScheduleTime:  task.ScheduleTime,
			CompletedTime: task.CompletedTime,
			EndDate:       endDateValue(task.EndDate),
			Status:        task.Status,
			GoalID:        task.GoalID.String(),
		})
	}
	return &tasksEntity, nil
}

// GetUserIdByTaskId resolves the owning user for a task by walking task -> goal
// -> user. The previous version returned the goal id, which is what caused
// reminders to be published to a connection key no client ever registers under.
func (t *taskRepository) GetUserIdByTaskId(ctx context.Context, taskID string) (string, error) {
	var userId string
	err := t.db.WithContext(ctx).
		Model(&dbmodels.TodoTaskDB{}).
		Select("goals.user_id").
		Joins("JOIN goals ON goals.id = todo_task_dbs.goal_id").
		Where("todo_task_dbs.id = ?", taskID).
		Scan(&userId).Error
	if err != nil {
		return "", err
	}
	if userId == "" {
		return "", usecase.ErrTaskNotFound
	}
	return userId, nil
}

// GetUserIdByGoalId resolves the owning user for a goal, used to authorise
// writes that address a goal by id.
func (t *taskRepository) GetUserIdByGoalId(ctx context.Context, goalId string) (string, error) {
	var goal dbmodels.GoalDB
	if err := t.db.WithContext(ctx).Where("id = ?", goalId).First(&goal).Error; err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return "", interfaces.ErrNotFound
		}
		return "", err
	}
	return goal.UserID.String(), nil
}

// UpdateTaskStatus flips a task between pending and completed. completed_time is
// stamped on completion and zeroed on reopen so the two states cannot disagree.
func (t *taskRepository) UpdateTaskStatus(ctx context.Context, taskID string, status string) (*entities.Task, error) {
	uuidTaskId, err := uuid.Parse(taskID)
	if err != nil {
		return nil, err
	}

	var completedAt time.Time
	if status == dtos.TaskStatusCompleted {
		completedAt = time.Now().UTC()
	}

	var task dbmodels.TodoTaskDB
	err = t.db.WithContext(ctx).
		Model(&dbmodels.TodoTaskDB{}).
		Where("id = ?", uuidTaskId).
		Updates(map[string]interface{}{
			"status":         status,
			"completed_time": completedAt,
		}).
		First(&task).Error
	if err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return nil, usecase.ErrTaskNotFound
		}
		return nil, err
	}

	return &entities.Task{
		ID:            task.ID.String(),
		Title:         task.Title,
		ScheduleTime:  task.ScheduleTime.UTC(),
		CompletedTime: task.CompletedTime.UTC(),
		EndDate:       endDateValue(task.EndDate),
		Status:        task.Status,
		GoalID:        task.GoalID.String(),
	}, nil
}

// DeleteById removes a task along with the questions and options attached to it.
func (t *taskRepository) DeleteById(ctx context.Context, taskId string) error {
	uuidTaskId, err := uuid.Parse(taskId)
	if err != nil {
		return err
	}

	return t.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		questionSubQuery := tx.Model(&dbmodels.QuestionDB{}).
			Select("id").
			Where("todo_id = ?", uuidTaskId)

		if err := tx.Where("question_id IN (?)", questionSubQuery).
			Delete(&dbmodels.QuestionOptionDB{}).Error; err != nil {
			return err
		}
		if err := tx.Where("todo_id = ?", uuidTaskId).
			Delete(&dbmodels.QuestionDB{}).Error; err != nil {
			return err
		}
		return tx.Where("id = ?", uuidTaskId).Delete(&dbmodels.TodoTaskDB{}).Error
	})
}
