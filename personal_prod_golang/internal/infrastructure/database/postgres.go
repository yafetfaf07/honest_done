package database

import (
	"fmt"
	"log"
	"time"

	dbmodels "github.com/yafetfaf07/personal_prod.git/internal/infrastructure/database/db_models"
	"gorm.io/driver/postgres"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

// GORM database connect
func Connect(databaseUrl string) (*gorm.DB, error) {

	gormConnection, err := gorm.Open(postgres.Open(databaseUrl), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Info),
	})
	if err != nil {
		return nil, fmt.Errorf("database connection failed: %w", err)
	}
	sqlDb, err := gormConnection.DB()


	if err != nil {
		return nil, fmt.Errorf("Failed to get underlying sql.DB: %w", err)

	}
	if err := sqlDb.Ping(); err != nil {
		return nil, fmt.Errorf("unable to ping database: %w", err)
	}
	gormConnection.AutoMigrate(&dbmodels.UserDB{})
	gormConnection.AutoMigrate(&dbmodels.GoalDB{})
	gormConnection.AutoMigrate(&dbmodels.TodoTaskDB{})
	gormConnection.AutoMigrate(&dbmodels.QuestionDB{})
	gormConnection.AutoMigrate(&dbmodels.QuestionOptionDB{})
	gormConnection.AutoMigrate(&dbmodels.SelectedQuestionOptionDB{})
	gormConnection.AutoMigrate(&dbmodels.FocusSessionDB{})
	gormConnection.AutoMigrate(&dbmodels.UserIdentityDB{})
	repairQuestionTaskForeignKey(gormConnection)
	// gormConnection.Migrator().AlterColumn(&dbmodels.TodoTaskDB{}, "ScheduleTime")
	// gormConnection.Migrator().AlterColumn(&dbmodels.UserDB{}, "Password")
	gormConnection.Migrator().AlterColumn(&dbmodels.UserDB{}, "Name")

	// gormConnection.Migrator().AlterColumn(&dbmodels.TodoTaskDB{}, "Status")

	sqlDb.SetMaxIdleConns(10)
	sqlDb.SetMaxOpenConns(20)
	sqlDb.SetConnMaxLifetime(time.Hour)

	return gormConnection, nil
}

// repairQuestionTaskForeignKey fixes an older database where
// fk_question_dbs_todo_task_db still points at a legacy todo_tasks table
// instead of todo_task_dbs. Safe and idempotent to run on every startup.
func repairQuestionTaskForeignKey(db *gorm.DB) {
	var refTable string
	err := db.Raw(`
		SELECT confrelid::regclass::text
		FROM pg_constraint
		WHERE conname = 'fk_question_dbs_todo_task_db'
		  AND conrelid = 'question_dbs'::regclass
		LIMIT 1
	`).Scan(&refTable).Error
	if err != nil || refTable == "" || refTable == "todo_task_dbs" {
		return
	}

	log.Printf("Repairing fk_question_dbs_todo_task_db (was referencing %q, repointing to todo_task_dbs)", refTable)
	stmts := []string{
		`ALTER TABLE question_dbs DROP CONSTRAINT IF EXISTS fk_question_dbs_todo_task_db`,
		`DELETE FROM selected_question_options WHERE question_id IN (SELECT id FROM question_dbs WHERE todo_id NOT IN (SELECT id FROM todo_task_dbs))`,
		`DELETE FROM question_options WHERE question_id IN (SELECT id FROM question_dbs WHERE todo_id NOT IN (SELECT id FROM todo_task_dbs))`,
		`DELETE FROM question_dbs WHERE todo_id NOT IN (SELECT id FROM todo_task_dbs)`,
		`ALTER TABLE question_dbs ADD CONSTRAINT fk_question_dbs_todo_task_db FOREIGN KEY (todo_id) REFERENCES todo_task_dbs(id) ON DELETE CASCADE`,
	}
	for _, stmt := range stmts {
		if err := db.Exec(stmt).Error; err != nil {
			log.Printf("repairQuestionTaskForeignKey failed on %q: %v", stmt, err)
			return
		}
	}
}
