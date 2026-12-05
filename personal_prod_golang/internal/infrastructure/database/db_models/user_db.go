package dbmodels

type UserDB struct {
	Name string `gorm:"not null"`
	// Unique and partial: without it, registering the same email twice silently
	// creates two accounts, and login then resolves to an arbitrary one. The
	// partial predicate keeps a soft-deleted account from blocking reuse.
	Email    string `gorm:"uniqueIndex:idx_users_email,where:deleted_at IS NULL"`
	// Empty for OAuth-only accounts; Login rejects empty hashes explicitly.
	Password string `gorm:"default:''"`
	// Global coach preference applied to newly created goals: sunny | spark | grind.
	CoachType string `gorm:"not null;default:'spark'"`
	// Profile photo URL synced from Google OAuth when available.
	AvatarURL string `gorm:"default:''"`
	// Stores only the versioned Base64 AES-GCM envelope, never a provider key.
	OpenRouterAPIKeyEncrypted *string  `gorm:"column:openrouter_api_key_encrypted;type:text"`
	Goals                     []GoalDB `gorm:"foreignKey:UserID"`
	GormModel
}

func (UserDB) TableName() string {
	return "users"
}
