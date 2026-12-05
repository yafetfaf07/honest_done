package usecases

import (
	"context"
	"errors"
	"testing"

	"github.com/google/uuid"
	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/security"
)

type memUserRepo struct {
	byID    map[string]*entities.User
	byEmail map[string]*entities.User
}

func newMemUserRepo() *memUserRepo {
	return &memUserRepo{
		byID:    map[string]*entities.User{},
		byEmail: map[string]*entities.User{},
	}
}

func (m *memUserRepo) Create(_ context.Context, u *entities.User) (*entities.User, error) {
	cp := *u
	cp.ID = uuid.New().String()
	m.byID[cp.ID] = &cp
	m.byEmail[cp.Email] = &cp
	return &cp, nil
}
func (m *memUserRepo) UserExists(_ context.Context, email string) (bool, error) {
	_, ok := m.byEmail[email]
	return ok, nil
}
func (m *memUserRepo) FindByEmail(_ context.Context, email string) (*entities.User, error) {
	u, ok := m.byEmail[email]
	if !ok {
		return nil, interfaces.ErrNotFound
	}
	cp := *u
	return &cp, nil
}
func (m *memUserRepo) FindById(_ context.Context, id string) (*entities.User, error) {
	u, ok := m.byID[id]
	if !ok {
		return nil, interfaces.ErrNotFound
	}
	cp := *u
	return &cp, nil
}
func (m *memUserRepo) SaveEncryptedOpenRouterKey(context.Context, string, string) error { return nil }
func (m *memUserRepo) GetEncryptedOpenRouterKey(context.Context, string) (string, error) {
	return "", nil
}
func (m *memUserRepo) DeleteEncryptedOpenRouterKey(context.Context, string) error { return nil }

type memIdentityRepo struct {
	items map[string]*entities.UserIdentity
}

func newMemIdentityRepo() *memIdentityRepo {
	return &memIdentityRepo{items: map[string]*entities.UserIdentity{}}
}

func (m *memIdentityRepo) FindByProvider(_ context.Context, provider, sub string) (*entities.UserIdentity, error) {
	id, ok := m.items[provider+":"+sub]
	if !ok {
		return nil, interfaces.ErrNotFound
	}
	cp := *id
	return &cp, nil
}

func (m *memIdentityRepo) Create(_ context.Context, identity *entities.UserIdentity) (*entities.UserIdentity, error) {
	cp := *identity
	cp.ID = uuid.New().String()
	m.items[cp.Provider+":"+cp.ProviderUserID] = &cp
	return &cp, nil
}

type fakeGoogleVerifier struct {
	claims *security.GoogleClaims
	err    error
}

func (f *fakeGoogleVerifier) VerifyIDToken(context.Context, string) (*security.GoogleClaims, error) {
	if f.err != nil {
		return nil, f.err
	}
	return f.claims, nil
}

func TestGoogleOAuthCreatesLinksAndReusesUser(t *testing.T) {
	users := newMemUserRepo()
	identities := newMemIdentityRepo()
	jwtSvc := security.NewJWTService("test-secret")
	hashSvc := security.NewBcrypt()
	verifier := &fakeGoogleVerifier{
		claims: &security.GoogleClaims{
			Subject:       "google-sub-123",
			Email:         "yafet@example.com",
			EmailVerified: true,
			Name:          "Yafet",
		},
	}

	svc := NewUserService(users, hashSvc, jwtSvc).WithGoogleOAuth(identities, verifier)
	ctx := context.Background()

	// First sign-in creates a new user + identity.
	first, err := svc.LoginWithGoogle(ctx, "valid-token")
	if err != nil {
		t.Fatalf("first google login failed: %v", err)
	}
	if first.Email != "yafet@example.com" || first.AccessToken == "" || first.RefreshToken == "" {
		t.Fatalf("unexpected first response: %+v", first)
	}

	// Second sign-in returns the exact same user ID.
	second, err := svc.LoginWithGoogle(ctx, "valid-token")
	if err != nil {
		t.Fatalf("second google login failed: %v", err)
	}
	if second.ID != first.ID {
		t.Fatalf("expected same user id %s, got %s", first.ID, second.ID)
	}

	// Password login on an OAuth-only account must be rejected.
	if _, err := svc.Login(ctx, &dtos.LoginUser{Email: "yafet@example.com", Password: "password123"}); !errors.Is(err, ErrOAuthOnlyAccount) {
		t.Fatalf("expected ErrOAuthOnlyAccount, got %v", err)
	}
}

func TestGoogleOAuthLinksExistingEmailUser(t *testing.T) {
	users := newMemUserRepo()
	identities := newMemIdentityRepo()
	jwtSvc := security.NewJWTService("test-secret")
	hashSvc := security.NewBcrypt()

	existing, _ := users.Create(context.Background(), &entities.User{
		Name:     "Existing",
		Email:    "existing@example.com",
		Password: "hashed-password",
	})

	verifier := &fakeGoogleVerifier{
		claims: &security.GoogleClaims{
			Subject:       "google-sub-999",
			Email:         "existing@example.com",
			EmailVerified: true,
			Name:          "Existing Google",
		},
	}

	svc := NewUserService(users, hashSvc, jwtSvc).WithGoogleOAuth(identities, verifier)
	res, err := svc.LoginWithGoogle(context.Background(), "token")
	if err != nil {
		t.Fatalf("google login failed: %v", err)
	}
	if res.ID != existing.ID {
		t.Fatalf("expected linked user %s, got %s", existing.ID, res.ID)
	}
}

func TestGoogleOAuthRejectsInvalidToken(t *testing.T) {
	svc := NewUserService(newMemUserRepo(), security.NewBcrypt(), security.NewJWTService("s")).
		WithGoogleOAuth(newMemIdentityRepo(), &fakeGoogleVerifier{err: security.ErrInvalidGoogleToken})

	_, err := svc.LoginWithGoogle(context.Background(), "bad")
	if !errors.Is(err, security.ErrInvalidGoogleToken) {
		t.Fatalf("expected ErrInvalidGoogleToken, got %v", err)
	}
}
