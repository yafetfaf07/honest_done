package dbmodels

import "github.com/google/uuid"

type UserIdentityDB struct {
	GormModel
	UserID         uuid.UUID `gorm:"not null;index"`
	User           UserDB    `gorm:"foreignKey:UserID"`
	Provider       string    `gorm:"not null;uniqueIndex:idx_provider_subject,priority:1,where:deleted_at IS NULL"`
	ProviderUserID string    `gorm:"not null;uniqueIndex:idx_provider_subject,priority:2,where:deleted_at IS NULL"`
	AvatarURL      string
}

func (UserIdentityDB) TableName() string {
	return "user_identities"
}
