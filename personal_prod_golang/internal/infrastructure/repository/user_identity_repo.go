package repository

import (
	"context"
	"errors"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
	dbmodels "github.com/yafetfaf07/personal_prod.git/internal/infrastructure/database/db_models"
	"gorm.io/gorm"
)

type userIdentityRepository struct {
	db *gorm.DB
}

func NewUserIdentityRepo(db *gorm.DB) *userIdentityRepository {
	return &userIdentityRepository{db: db}
}

func (r *userIdentityRepository) FindByProvider(ctx context.Context, provider string, providerUserID string) (*entities.UserIdentity, error) {
	var row dbmodels.UserIdentityDB
	err := r.db.WithContext(ctx).
		Where("provider = ? AND provider_user_id = ?", provider, providerUserID).
		First(&row).Error
	if err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return nil, interfaces.ErrNotFound
		}
		return nil, err
	}
	return &entities.UserIdentity{
		ID:             row.ID.String(),
		UserID:         row.UserID.String(),
		Provider:       row.Provider,
		ProviderUserID: row.ProviderUserID,
		AvatarURL:      row.AvatarURL,
	}, nil
}

func (r *userIdentityRepository) Create(ctx context.Context, identity *entities.UserIdentity) (*entities.UserIdentity, error) {
	uid, err := uuid.Parse(identity.UserID)
	if err != nil {
		return nil, err
	}
	row := dbmodels.UserIdentityDB{
		GormModel:      dbmodels.GormModel{ID: uuid.New()},
		UserID:         uid,
		Provider:       identity.Provider,
		ProviderUserID: identity.ProviderUserID,
		AvatarURL:      identity.AvatarURL,
	}
	if err := r.db.WithContext(ctx).Create(&row).Error; err != nil {
		return nil, err
	}
	return &entities.UserIdentity{
		ID:             row.ID.String(),
		UserID:         row.UserID.String(),
		Provider:       row.Provider,
		ProviderUserID: row.ProviderUserID,
		AvatarURL:      row.AvatarURL,
	}, nil
}
