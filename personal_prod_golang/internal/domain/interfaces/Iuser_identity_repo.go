package interfaces

import (
	"context"

	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
)

type IUserIdentityRepo interface {
	FindByProvider(ctx context.Context, provider string, providerUserID string) (*entities.UserIdentity, error)
	Create(ctx context.Context, identity *entities.UserIdentity) (*entities.UserIdentity, error)
}
