package handlers

import (
	"context"
	"errors"
	"io"
	"log"
	"net/http"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"github.com/redis/go-redis/v9"
	"github.com/yafetfaf07/personal_prod.git/internal/application/docparse"
	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	aiusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/ai"
	usecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/task"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/http/middleware"
)

type TaskHandler struct {
	taskService   *usecase.TaskService
	taskGenerator *usecase.TaskGenerator
}

func NewTaskHandler(service *usecase.TaskService, generator *usecase.TaskGenerator) *TaskHandler {
	return &TaskHandler{
		taskService:   service,
		taskGenerator: generator,
	}
}

const (
	taskListCachePath       = "/api/v1/task/getTask"
	goalListCachePath       = "/api/v1/goal/getGoal"
	insightsWeeklyCachePath = "/api/v1/insights/weekly"
)

func (t *TaskHandler) AddTaskHandler(redis *redis.Client) gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()
		var request dtos.CreateTask
		userId := c.GetString("user_id")
		id := c.Param("goal_id")
		goal_id, err := uuid.Parse(id)

		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "the params should be type of uuid"})
			return
		}

		if err := c.ShouldBindBodyWithJSON(&request); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			return
		}
		res, err := t.taskService.CreateTask(ctx, &request, goal_id.String(), userId)

		if err != nil {
			switch {
			case errors.Is(err, usecase.ErrGoalForbidden):
				c.JSON(http.StatusForbidden, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrScheduleTimeConflict):
				c.JSON(http.StatusConflict, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrGoalIdEmpty), errors.Is(err, usecase.ErrUserIdEmpty):
				c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrGoalNotFound):
				c.JSON(http.StatusNotFound, gin.H{"error": err.Error()})
			default:
				c.JSON(http.StatusInternalServerError, gin.H{"Unknown error happened": err.Error()})
			}
			return
		}
		invalidateTaskCache(ctx, redis, userId)
		c.JSON(http.StatusCreated, res)
	}
}

func (t *TaskHandler) GetTaskByUserIdHandler() gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()
		userId := c.GetString("user_id")
		tasks, err := t.taskService.GetTask(ctx, userId)

		if err != nil {
			if errors.Is(err, usecase.UserIdInvalidError) {
				c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
				return
			}
			if errors.Is(err, usecase.NoTaskFoundError) {
				// Missing return here used to fall through and write a second
				// JSON document, producing a body no strict decoder can parse.
				c.JSON(http.StatusNotFound, gin.H{"error": err.Error()})
				return
			}
			c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
			return
		}
		c.JSON(http.StatusOK, tasks)
	}
}

// CompleteTaskHandler marks a task done.
func (t *TaskHandler) CompleteTaskHandler(redis *redis.Client) gin.HandlerFunc {
	return t.setTaskStatusHandler(redis, true)
}

// UncompleteTaskHandler reopens a completed task.
func (t *TaskHandler) UncompleteTaskHandler(redis *redis.Client) gin.HandlerFunc {
	return t.setTaskStatusHandler(redis, false)
}

func (t *TaskHandler) setTaskStatusHandler(redis *redis.Client, completed bool) gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		taskId := c.Param("id")
		userId := c.GetString("user_id")

		res, err := t.taskService.SetTaskCompleted(ctx, taskId, userId, completed)
		if err != nil {
			switch {
			case errors.Is(err, usecase.ErrTaskForbidden):
				c.JSON(http.StatusForbidden, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrQuizIncomplete):
				c.JSON(http.StatusConflict, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrTaskNotFound):
				c.JSON(http.StatusNotFound, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrTaskIdEmpty), errors.Is(err, usecase.ErrUserIdEmpty):
				c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			default:
				c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
			}
			return
		}

		invalidateTaskCache(ctx, redis, userId)
		c.JSON(http.StatusOK, res)
	}
}

// DeleteTaskHandler removes a task along with its questions.
func (t *TaskHandler) DeleteTaskHandler(redis *redis.Client) gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		taskId := c.Param("id")
		userId := c.GetString("user_id")

		if err := t.taskService.DeleteTask(ctx, taskId, userId); err != nil {
			switch {
			case errors.Is(err, usecase.ErrTaskForbidden):
				c.JSON(http.StatusForbidden, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrTaskNotFound):
				c.JSON(http.StatusNotFound, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrTaskIdEmpty), errors.Is(err, usecase.ErrUserIdEmpty):
				c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			default:
				c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
			}
			return
		}

		invalidateTaskCache(ctx, redis, userId)
		c.JSON(http.StatusNoContent, nil)
	}
}

// invalidateTaskCache drops both the task list and the goal list. Goal progress
// is derived from task completion counts, so any task mutation changes the goal
// payload too; invalidating only the task cache served a stale progress value.
func invalidateTaskCache(ctx context.Context, redis *redis.Client, userId string) {
	keys := []string{
		middleware.CacheKey(userId, taskListCachePath),
		middleware.CacheKey(userId, goalListCachePath),
		middleware.CacheKey(userId, insightsWeeklyCachePath),
	}
	if err := redis.Del(ctx, keys...).Err(); err != nil {
		log.Printf("failed to invalidate task cache: %v", err)
	}
}

// GenerateTasksHandler creates a batch of AI-generated tasks (and quizzes) for
// a goal and persists them to Postgres. Accepts either multipart/form-data with
// an optional PDF/DOCX file (<= 10 MB, converted to compact Markdown) or JSON.
func (t *TaskHandler) GenerateTasksHandler(redis *redis.Client) gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 60*time.Second)
		defer cancel()

		userId := c.GetString("user_id")
		goalId, err := uuid.Parse(c.Param("goal_id"))
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "the params should be type of uuid"})
			return
		}

		var request dtos.GenerateTasksRequest
		contentType := c.GetHeader("Content-Type")
		if strings.HasPrefix(contentType, "multipart/form-data") {
			// Cap entire multipart body to 10 MB + 1 MB overhead for form metadata.
			c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, docparse.MaxDocumentBytes+(1<<20))
			if err := c.Request.ParseMultipartForm(docparse.MaxDocumentBytes); err != nil {
				var maxErr *http.MaxBytesError
				if errors.As(err, &maxErr) {
					c.JSON(http.StatusRequestEntityTooLarge, gin.H{"error": docparse.ErrFileTooLarge.Error()})
					return
				}
				c.JSON(http.StatusBadRequest, gin.H{"error": "invalid multipart upload"})
				return
			}

			if rawStart := strings.TrimSpace(c.PostForm("start_date")); rawStart != "" {
				if parsed, err := time.Parse(time.RFC3339, rawStart); err == nil {
					request.StartDate = parsed
				}
			}

			fileHeader, err := c.FormFile("file")
			if err == nil && fileHeader != nil {
				if fileHeader.Size > docparse.MaxDocumentBytes {
					c.JSON(http.StatusRequestEntityTooLarge, gin.H{"error": docparse.ErrFileTooLarge.Error()})
					return
				}
				f, err := fileHeader.Open()
				if err != nil {
					c.JSON(http.StatusBadRequest, gin.H{"error": "could not read uploaded file"})
					return
				}
				defer f.Close()

				data, err := io.ReadAll(io.LimitReader(f, docparse.MaxDocumentBytes+1))
				if err != nil {
					c.JSON(http.StatusBadRequest, gin.H{"error": "could not read uploaded file"})
					return
				}
				markdown, err := docparse.ExtractDocumentMarkdown(fileHeader.Filename, data)
				if err != nil {
					status := http.StatusBadRequest
					if errors.Is(err, docparse.ErrFileTooLarge) {
						status = http.StatusRequestEntityTooLarge
					}
					c.JSON(status, gin.H{"error": err.Error()})
					return
				}
				request.MaterialMarkdown = markdown
			}
		} else if c.Request.ContentLength > 0 {
			if err := c.ShouldBindBodyWithJSON(&request); err != nil {
				c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
				return
			}
		}

		res, err := t.taskGenerator.GenerateTasks(ctx, &request, goalId.String(), userId)
		if err != nil {
			switch {
			case errors.Is(err, usecase.ErrGoalForbidden):
				c.JSON(http.StatusForbidden, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrGoalNotFound):
				c.JSON(http.StatusNotFound, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrScheduleTimeConflict):
				c.JSON(http.StatusConflict, gin.H{"error": err.Error()})
			case errors.Is(err, aiusecase.ErrProviderKeyNotFound):
				c.JSON(http.StatusBadRequest, gin.H{"error": "Add your OpenRouter API key in Profile before generating AI tasks."})
			case errors.Is(err, aiusecase.ErrEncryptionUnavailable):
				c.JSON(http.StatusServiceUnavailable, gin.H{"error": err.Error()})
			case errors.Is(err, aiusecase.ErrOpenRouterUnavailable), errors.Is(err, usecase.ErrInvalidAIPlan):
				c.JSON(http.StatusBadGateway, gin.H{"error": err.Error()})
			case errors.Is(err, usecase.ErrGoalTargetDateMissing),
				errors.Is(err, usecase.ErrGoalTargetDatePassed),
				errors.Is(err, usecase.ErrNoRoomForTasks),
				errors.Is(err, usecase.ErrGoalIdEmpty),
				errors.Is(err, usecase.ErrUserIdEmpty):
				c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			default:
				c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
			}
			return
		}

		invalidateTaskCache(ctx, redis, userId)
		c.JSON(http.StatusCreated, res)
	}
}
