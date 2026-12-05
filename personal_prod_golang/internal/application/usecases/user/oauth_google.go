package usecases

import (
	"context"
	"errors"
	"strings"

	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/security"
)

func (u *UserService) LoginWithGoogle(ctx context.Context, idToken string) (*dtos.CreateAndLoginResponse, error) {
	if u.googleVerifier == nil || u.identityRepo == nil {
		return nil, security.ErrGoogleNotConfigured
	}

	claims, err := u.googleVerifier.VerifyIDToken(ctx, idToken)
	if err != nil {
		return nil, err
	}

	var user *entities.User

	// 1. Check existing Google identity.
	identity, err := u.identityRepo.FindByProvider(ctx, entities.ProviderGoogle, claims.Subject)
	if err == nil && identity != nil {
		user, err = u.userRepo.FindById(ctx, identity.UserID)
		if err != nil {
			return nil, err
		}
	} else if err != nil && !errors.Is(err, interfaces.ErrNotFound) {
		return nil, err
	}

	// 2. If not linked yet, link to an existing account with the same verified email
	//    or create a new passwordless user.
	if user == nil {
		existing, findErr := u.userRepo.FindByEmail(ctx, claims.Email)
		if findErr == nil && existing != nil {
			user = existing
		} else {
			name := claims.Name
			if name == "" {
				name = strings.Split(claims.Email, "@")[0]
			}
			created, createErr := u.userRepo.Create(ctx, &entities.User{
				Name:      name,
				Email:     claims.Email,
				Password:  "",
				AvatarURL: claims.Picture,
			})
			if createErr != nil {
				return nil, createErr
			}
			user = created
		}

		if _, linkErr := u.identityRepo.Create(ctx, &entities.UserIdentity{
			UserID:         user.ID,
			Provider:       entities.ProviderGoogle,
			ProviderUserID: claims.Subject,
			AvatarURL:      claims.Picture,
		}); linkErr != nil {
			return nil, linkErr
		}
	}

	// Keep the user's profile avatar synced with their latest Google picture.
	if claims.Picture != "" && user.AvatarURL != claims.Picture {
		if updater, ok := u.userRepo.(interface {
			UpdateAvatarURL(ctx context.Context, userID string, avatarURL string) error
		}); ok {
			_ = updater.UpdateAvatarURL(ctx, user.ID, claims.Picture)
			user.AvatarURL = claims.Picture
		}
	}

	accessToken, err := u.jwtService.GenerateAccessToken(user.ID)
	if err != nil {
		return nil, err
	}
	refreshToken, err := u.jwtService.GenerateRefreshToken(user.ID)
	if err != nil {
		return nil, err
	}

	return &dtos.CreateAndLoginResponse{
		ID:           user.ID,
		Name:         user.Name,
		Email:        user.Email,
		AccessToken:  accessToken,
		RefreshToken: refreshToken,
	}, nil
}
