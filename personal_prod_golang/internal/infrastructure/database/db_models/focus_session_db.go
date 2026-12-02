package dbmodels

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

type FocusSessionDB struct {
	GormModel
	UserID         uuid.UUID  `gorm:"not null;index:idx_focus_user_started,priority:1"`
	User           UserDB     `gorm:"foreignKey:UserID"`
	GoalID         *uuid.UUID `gorm:"index"`
	Goal           *GoalDB    `gorm:"foreignKey:GoalID"`
	TaskID         *uuid.UUID `gorm:"index"`
	Task           *TodoTaskDB `gorm:"foreignKey:TaskID"`
	Title          string     `gorm:"not null"`
	Status         string     `gorm:"not null;default:'running';index"`
	PlannedMinutes int        `gorm:"not null;default:25"`
	StartedAt      time.Time  `gorm:"not null;index:idx_focus_user_started,priority:2"`
	EndedAt        *time.Time
	PausedAt       *time.Time
	FocusedSeconds int `gorm:"not null;default:0"`
	PausedSeconds  int `gorm:"not null;default:0"`
	PauseCount     int `gorm:"not null;default:0"`
	SwitchCount    int `gorm:"not null;default:0"`
}

func (FocusSessionDB) TableName() string {
	return "focus_sessions"
}

func (f *FocusSessionDB) BeforeSave(tx *gorm.DB) error {
	if !f.StartedAt.IsZero() {
		f.StartedAt = f.StartedAt.In(utc3Location)
	}
	if f.EndedAt != nil && !f.EndedAt.IsZero() {
		t := f.EndedAt.In(utc3Location)
		f.EndedAt = &t
	}
	if f.PausedAt != nil && !f.PausedAt.IsZero() {
		t := f.PausedAt.In(utc3Location)
		f.PausedAt = &t
	}
	return nil
}

func (f *FocusSessionDB) AfterFind(tx *gorm.DB) error {
	if !f.StartedAt.IsZero() {
		f.StartedAt = f.StartedAt.In(utc3Location)
	}
	if f.EndedAt != nil && !f.EndedAt.IsZero() {
		t := f.EndedAt.In(utc3Location)
		f.EndedAt = &t
	}
	if f.PausedAt != nil && !f.PausedAt.IsZero() {
		t := f.PausedAt.In(utc3Location)
		f.PausedAt = &t
	}
	return nil
}
