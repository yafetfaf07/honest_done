package repository

import (
	"context"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	dbmodels "github.com/yafetfaf07/personal_prod.git/internal/infrastructure/database/db_models"
	"gorm.io/gorm"
)

type userRepository struct {
	db *gorm.DB
}

func NewUserRepo(db *gorm.DB) *userRepository {
	return &userRepository{
		db: db,
	}
}

func (u *userRepository) Create(ctx context.Context, user *entities.User) (*entities.User, error) {
	user_db := dbmodels.UserDB{
		Name:      user.Name,
		Email:     user.Email,
		Password:  user.Password,
		CoachType: entities.NormalizeCoach(user.CoachType),
		AvatarURL: user.AvatarURL,
	}
	user_db.ID = uuid.New()
	err := u.db.WithContext(ctx).Create(&user_db).Error
	if err != nil {
		return nil, err
	}

	user_entity := &entities.User{
		ID:        user_db.ID.String(),
		Name:      user_db.Name,
		Email:     user_db.Email,
		Password:  user_db.Password,
		CoachType: entities.NormalizeCoach(user_db.CoachType),
		AvatarURL: user_db.AvatarURL,
	}

	return user_entity, nil
}

func (u *userRepository) UserExists(ctx context.Context, email string) (bool, error) {
	var user dbmodels.UserDB
	err := u.db.WithContext(ctx).Where("email = ?", email).First(&user).Error
	if err != nil {
		if err == gorm.ErrRecordNotFound {
			return false, nil
		}
		return false, err
	}
	return true, nil
}

func (u *userRepository) FindById(ctx context.Context, id string) (*entities.User, error) {
	uuidUserId, err := uuid.Parse(id)
	if err != nil {
		return nil, err
	}
	var user dbmodels.UserDB
	if err := u.db.WithContext(ctx).Where("id = ?", uuidUserId).First(&user).Error; err != nil {
		return nil, err
	}
	return &entities.User{
		ID:        user.ID.String(),
		Name:      user.Name,
		Email:     user.Email,
		CoachType: entities.NormalizeCoach(user.CoachType),
		AvatarURL: user.AvatarURL,
	}, nil
}

func (u *userRepository) FindByEmail(ctx context.Context, email string) (*entities.User, error) {
	var user dbmodels.UserDB
	err := u.db.WithContext(ctx).Where("email = ?", email).First(&user).Error
	if err != nil {
		return nil, err
	}
	return &entities.User{
		ID:        user.ID.String(),
		Name:      user.Name,
		Email:     user.Email,
		Password:  user.Password,
		CoachType: entities.NormalizeCoach(user.CoachType),
		AvatarURL: user.AvatarURL,
	}, nil
}

func (u *userRepository) UpdateAvatarURL(ctx context.Context, userID string, avatarURL string) error {
	uuidUserID, err := uuid.Parse(userID)
	if err != nil {
		return err
	}
	return u.db.WithContext(ctx).
		Model(&dbmodels.UserDB{}).
		Where("id = ?", uuidUserID).
		Update("avatar_url", avatarURL).Error
}

func (u *userRepository) UpdateCoachType(ctx context.Context, userID string, coachType string) error {
	uuidUserID, err := uuid.Parse(userID)
	if err != nil {
		return err
	}
	result := u.db.WithContext(ctx).
		Model(&dbmodels.UserDB{}).
		Where("id = ?", uuidUserID).
		Update("coach_type", entities.NormalizeCoach(coachType))
	if result.Error != nil {
		return result.Error
	}
	if result.RowsAffected == 0 {
		return gorm.ErrRecordNotFound
	}
	return nil
}

// SaveEncryptedOpenRouterKey persists only ciphertext. The plaintext key is
// encrypted by the application before this repository is called.
func (u *userRepository) SaveEncryptedOpenRouterKey(ctx context.Context, userID string, encryptedKey string) error {
	uuidUserID, err := uuid.Parse(userID)
	if err != nil {
		return err
	}
	result := u.db.WithContext(ctx).
		Model(&dbmodels.UserDB{}).
		Where("id = ?", uuidUserID).
		Update("openrouter_api_key_encrypted", encryptedKey)
	if result.Error != nil {
		return result.Error
	}
	if result.RowsAffected == 0 {
		return gorm.ErrRecordNotFound
	}
	return nil
}

// GetEncryptedOpenRouterKey returns ciphertext only; callers decrypt it in
// memory immediately before making an upstream provider request.
func (u *userRepository) GetEncryptedOpenRouterKey(ctx context.Context, userID string) (string, error) {
	uuidUserID, err := uuid.Parse(userID)
	if err != nil {
		return "", err
	}
	var user dbmodels.UserDB
	if err := u.db.WithContext(ctx).
		Select("id", "openrouter_api_key_encrypted").
		Where("id = ?", uuidUserID).
		First(&user).Error; err != nil {
		return "", err
	}
	if user.OpenRouterAPIKeyEncrypted == nil {
		return "", nil
	}
	return *user.OpenRouterAPIKeyEncrypted, nil
}

func (u *userRepository) DeleteEncryptedOpenRouterKey(ctx context.Context, userID string) error {
	uuidUserID, err := uuid.Parse(userID)
	if err != nil {
		return err
	}
	result := u.db.WithContext(ctx).
		Model(&dbmodels.UserDB{}).
		Where("id = ?", uuidUserID).
		Update("openrouter_api_key_encrypted", nil)
	if result.Error != nil {
		return result.Error
	}
	if result.RowsAffected == 0 {
		return gorm.ErrRecordNotFound
	}
	return nil
}
