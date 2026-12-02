package usecases

import (
	"context"
	"encoding/base64"
	"io"
	"net/http"
	"strings"
	"testing"

	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/security"
)

type memoryUserRepo struct {
	encrypted string
}

func (r *memoryUserRepo) Create(context.Context, *entities.User) (*entities.User, error) {
	panic("not used")
}
func (r *memoryUserRepo) UserExists(context.Context, string) (bool, error) { panic("not used") }
func (r *memoryUserRepo) FindByEmail(context.Context, string) (*entities.User, error) {
	panic("not used")
}
func (r *memoryUserRepo) FindById(context.Context, string) (*entities.User, error) {
	panic("not used")
}
func (r *memoryUserRepo) SaveEncryptedOpenRouterKey(_ context.Context, _, encrypted string) error {
	r.encrypted = encrypted
	return nil
}
func (r *memoryUserRepo) GetEncryptedOpenRouterKey(context.Context, string) (string, error) {
	return r.encrypted, nil
}
func (r *memoryUserRepo) DeleteEncryptedOpenRouterKey(context.Context, string) error {
	r.encrypted = ""
	return nil
}

type roundTripFunc func(*http.Request) (*http.Response, error)

func (f roundTripFunc) RoundTrip(request *http.Request) (*http.Response, error) {
	return f(request)
}

func TestSaveKeyEncryptsAndChatUsesDecryptedKey(t *testing.T) {
	master := base64.StdEncoding.EncodeToString([]byte("01234567890123456789012345678901"))
	encryptor, err := security.NewSecretEncryptor(master)
	if err != nil {
		t.Fatal(err)
	}
	repo := &memoryUserRepo{}
	service := NewOpenRouterService(repo, encryptor)
	const apiKey = "sk-or-v1-test-key-do-not-persist-plaintext"

	if err := service.SaveKey(context.Background(), "user-123", apiKey); err != nil {
		t.Fatalf("SaveKey() error = %v", err)
	}
	if repo.encrypted == "" || strings.Contains(repo.encrypted, apiKey) {
		t.Fatal("repository must contain ciphertext, not the plaintext key")
	}
	configured, err := service.Configured(context.Background(), "user-123")
	if err != nil || !configured {
		t.Fatalf("Configured() = %v, %v; want true, nil", configured, err)
	}

	service.httpClient = &http.Client{Transport: roundTripFunc(func(request *http.Request) (*http.Response, error) {
		if got := request.Header.Get("Authorization"); got != "Bearer "+apiKey {
			t.Errorf("Authorization header = %q, want configured key", got)
		}
		body, err := io.ReadAll(request.Body)
		if err != nil {
			t.Errorf("read request: %v", err)
		}
		if strings.Contains(string(body), apiKey) {
			t.Error("API key must not be sent in the JSON body")
		}
		return &http.Response{
			StatusCode: http.StatusOK,
			Header:     make(http.Header),
			Body:       io.NopCloser(strings.NewReader(`{"model":"test/model","choices":[{"message":{"content":"hello"}}]}`)),
		}, nil
	})}

	response, err := service.Chat(context.Background(), "user-123", ChatRequest{
		Model:    "test/model",
		Messages: []ChatMessage{{Role: "user", Content: "hello"}},
	})
	if err != nil {
		t.Fatalf("Chat() error = %v", err)
	}
	if response.Content != "hello" {
		t.Fatalf("Chat() content = %q, want hello", response.Content)
	}
}

func TestSaveKeyRejectsUnexpectedKeyFormat(t *testing.T) {
	master := base64.StdEncoding.EncodeToString([]byte("01234567890123456789012345678901"))
	encryptor, _ := security.NewSecretEncryptor(master)
	service := NewOpenRouterService(&memoryUserRepo{}, encryptor)
	if err := service.SaveKey(context.Background(), "user-123", "not-an-openrouter-key"); err != ErrInvalidProviderKey {
		t.Fatalf("SaveKey() error = %v, want invalid key error", err)
	}
}
