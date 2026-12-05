package main

import (
	"context"
	"errors"
	"log"
	"os"

	"github.com/yafetfaf07/personal_prod.git/internal/application/services"
	aiusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/ai"
	focususecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/focus"
	goalusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/goal"
	insightsusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/insights"
	questionusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/question"
	taskusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/task"
	userusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/user"

	"github.com/yafetfaf07/personal_prod.git/internal/config"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/database"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/http/handlers"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/http/router"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/repository"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/security"
)

func main() {
	cfg, err := config.Load()

	if err != nil {
		log.Fatalf("Unable to load config %v", err)
	}

	db, err := database.Connect(cfg.DatabaseURL)
	if err != nil {
		log.Fatalf("An error occured during connection of database %v", err)

	}
	redisInit, err := database.InitRedis(cfg.RedisAddr)
	if err != nil {
		log.Fatalf("An error occured during connection to redis %v", err)

	}
	defer redisInit.Close()
	hashService := security.NewBcrypt()
	jwtService := security.NewJWTService(cfg.JWTSecret)

	// Use case passed repo as DI
	userRepo := repository.NewUserRepo(db)
	userIdentityRepo := repository.NewUserIdentityRepo(db)
	googleVerifier := security.NewGoogleTokenVerifier(cfg.GoogleClientID)
	if cfg.GoogleClientID == "" {
		log.Printf("WARNING: GOOGLE_CLIENT_ID is unset; Google OAuth sign-in is disabled")
	}
	userUsecase := userusecase.NewUserService(userRepo, hashService, jwtService).
		WithGoogleOAuth(userIdentityRepo, googleVerifier)
	userHandler := handlers.NewUserHandler(userUsecase, jwtService)

	secretEncryptor, err := security.NewSecretEncryptor(cfg.OpenRouterEncryptionKey)
	if err != nil && !errors.Is(err, security.ErrEncryptionKeyUnavailable) {
		log.Fatalf("Invalid OpenRouter encryption configuration: %v", err)
	}
	if errors.Is(err, security.ErrEncryptionKeyUnavailable) {
		log.Printf("WARNING: OPENROUTER_ENCRYPTION_KEY is unset; BYOK endpoints are disabled")
	}
	openRouterService := aiusecase.NewOpenRouterService(userRepo, secretEncryptor)
	openRouterHandler := handlers.NewOpenRouterHandler(openRouterService)

	// Repo passed DB as DI
	taskRepo := repository.NewTaskRepo(db)
	questionRepo := repository.NewQuestionRepo(db)
	taskUsecase := taskusecase.NewTaskService(taskRepo, questionRepo)
	// The generator needs the goal repo to clamp task end dates to the goal's
	// target date and question repo to seed mock quizzes until LLM integration.
	goalRepo := repository.NewGoalRepo(db)
	taskGenerator := taskusecase.NewTaskGenerator(taskRepo, goalRepo, questionRepo).
		WithAI(openRouterService, os.Getenv("OPENROUTER_TASK_MODEL"))
	taskHandler := handlers.NewTaskHandler(taskUsecase, taskGenerator)

	// Repo passed DB as DI
	goalUsecase := goalusecase.NewGoalService(goalRepo).WithUserRepo(userRepo)
	goalHandler := handlers.NewGoalHandler(goalUsecase)

	// Repo passed DB as DI
	questionUsecase := questionusecase.NewQuestionService(questionRepo)
	// Answering questions is the task completion gate: once every question on
	// a task is answered, the task flips to completed.
	answerUsecase := questionusecase.NewAnswerService(questionRepo, taskRepo)
	questionHandler := handlers.NewQuestionHandler(questionUsecase, answerUsecase)

	// Initialize connection manager for WebSocket
	connManager := handlers.NewConnectionManager()

	// websocket handler with connection manager
	websocketHandler := handlers.NewWsHandler(connManager)

	// Initialize notification service
	notificationService := services.NewNotificationService(taskRepo, connManager)

	// Focus sessions and weekly insights
	focusRepo := repository.NewFocusSessionRepo(db)
	focusUsecase := focususecase.NewFocusService(focusRepo, goalRepo, taskRepo)
	focusHandler := handlers.NewFocusHandler(focusUsecase)

	insightsUsecase := insightsusecase.NewInsightsService(focusRepo, goalRepo, taskRepo).WithQuestionRepo(questionRepo)
	insightsHandler := handlers.NewInsightsHandler(insightsUsecase)

	// Start the background task reminder scheduler
	go notificationService.StartTaskReminderScheduler(context.Background())

	r := router.SetupRouter(userHandler, taskHandler, goalHandler, questionHandler, openRouterHandler, focusHandler, insightsHandler, redisInit, websocketHandler, jwtService)
	log.Printf("Server running on port %s", cfg.Port)
	if err := r.Run(":" + cfg.Port); err != nil {
		log.Fatalf("Failed to start server: %v", err)
	}

}
