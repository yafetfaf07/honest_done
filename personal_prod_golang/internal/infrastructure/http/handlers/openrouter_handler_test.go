package handlers

import (
	"bytes"
	"context"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
	aiusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/ai"
	"github.com/yafetfaf07/personal_prod.git/internal/domain/entities"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/security"
)

type stubOpenRouterUserRepo struct {
	keys map[string]string
}

func (r *stubOpenRouterUserRepo) Create(context.Context, *entities.User) (*entities.User, error) {
	panic("not used")
}
func (r *stubOpenRouterUserRepo) UserExists(context.Context, string) (bool, error) { panic("not used") }
func (r *stubOpenRouterUserRepo) FindByEmail(context.Context, string) (*entities.User, error) {
	panic("not used")
}
func (r *stubOpenRouterUserRepo) FindById(context.Context, string) (*entities.User, error) {
	panic("not used")
}
func (r *stubOpenRouterUserRepo) SaveEncryptedOpenRouterKey(_ context.Context, userID, encryptedKey string) error {
	r.keys[userID] = encryptedKey
	return nil
}
func (r *stubOpenRouterUserRepo) GetEncryptedOpenRouterKey(_ context.Context, userID string) (string, error) {
	return r.keys[userID], nil
}
func (r *stubOpenRouterUserRepo) DeleteEncryptedOpenRouterKey(_ context.Context, userID string) error {
	delete(r.keys, userID)
	return nil
}

func newTestOpenRouterRouter(t *testing.T, withEncryptor bool) (*gin.Engine, *stubOpenRouterUserRepo) {
	t.Helper()
	gin.SetMode(gin.TestMode)

	repo := &stubOpenRouterUserRepo{keys: make(map[string]string)}
	var encryptor *security.SecretEncryptor
	if withEncryptor {
		master := base64.StdEncoding.EncodeToString([]byte("01234567890123456789012345678901"))
		var err error
		encryptor, err = security.NewSecretEncryptor(master)
		if err != nil {
			t.Fatalf("NewSecretEncryptor() error = %v", err)
		}
	}

	service := aiusecase.NewOpenRouterService(repo, encryptor)
	handler := NewOpenRouterHandler(service)

	r := gin.New()
	r.Use(func(c *gin.Context) {
		c.Set("user_id", "user-42")
		c.Next()
	})
	r.GET("/api/v1/user/openrouter-key", handler.GetKeyStatus())
	r.POST("/api/v1/user/openrouter-key", handler.SaveKey())
	r.DELETE("/api/v1/user/openrouter-key", handler.DeleteKey())
	r.POST("/api/v1/ai/chat", handler.Chat())
	return r, repo
}

func TestOpenRouterHandlerLifecycle(t *testing.T) {
	r, repo := newTestOpenRouterRouter(t, true)
	const secretKey = "sk-or-v1-handler-test-key-never-return"

	// 1. Initially unconfigured.
	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/api/v1/user/openrouter-key", nil))
	if w.Code != http.StatusOK {
		t.Fatalf("GET status = %d, want 200", w.Code)
	}
	var statusResp map[string]bool
	if err := json.Unmarshal(w.Body.Bytes(), &statusResp); err != nil || statusResp["configured"] {
		t.Fatalf("initial status = %s, want configured=false", w.Body.String())
	}

	// 2. Chat without a saved key returns 428 Precondition Required.
	chatPayload := `{"model":"openai/gpt-4o-mini","messages":[{"role":"user","content":"hi"}]}`
	w = httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodPost, "/api/v1/ai/chat", strings.NewReader(chatPayload))
	req.Header.Set("Content-Type", "application/json")
	r.ServeHTTP(w, req)
	if w.Code != http.StatusPreconditionRequired {
		t.Fatalf("POST /ai/chat without key = %d, want 428", w.Code)
	}

	// 3. Invalid key format returns 400.
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/api/v1/user/openrouter-key", strings.NewReader(`{"api_key":"bad-key"}`))
	req.Header.Set("Content-Type", "application/json")
	r.ServeHTTP(w, req)
	if w.Code != http.StatusBadRequest {
		t.Fatalf("POST invalid key = %d, want 400", w.Code)
	}

	// 4. Saving a valid key returns 200, stores ciphertext, and never echoes plaintext.
	saveBody, _ := json.Marshal(map[string]string{"api_key": secretKey})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/api/v1/user/openrouter-key", bytes.NewReader(saveBody))
	req.Header.Set("Content-Type", "application/json")
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("POST save key = %d, want 200; body=%s", w.Code, w.Body.String())
	}
	if strings.Contains(w.Body.String(), secretKey) {
		t.Fatal("save response leaked plaintext key")
	}
	stored := repo.keys["user-42"]
	if stored == "" || strings.Contains(stored, secretKey) {
		t.Fatal("stored key must be encrypted ciphertext")
	}

	// 5. Status reports configured=true without returning the secret.
	w = httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/api/v1/user/openrouter-key", nil))
	if w.Code != http.StatusOK {
		t.Fatalf("GET status after save = %d, want 200", w.Code)
	}
	if strings.Contains(w.Body.String(), secretKey) || strings.Contains(w.Body.String(), stored) {
		t.Fatal("status response must not contain plaintext or ciphertext key")
	}
	if err := json.Unmarshal(w.Body.Bytes(), &statusResp); err != nil || !statusResp["configured"] {
		t.Fatalf("status after save = %s, want configured=true", w.Body.String())
	}

	// 6. Deleting key returns 200 and clears stored ciphertext.
	w = httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodDelete, "/api/v1/user/openrouter-key", nil))
	if w.Code != http.StatusOK {
		t.Fatalf("DELETE key = %d, want 200", w.Code)
	}
	if repo.keys["user-42"] != "" {
		t.Fatal("expected stored key to be deleted")
	}
}

func TestOpenRouterHandlerReturns503WhenEncryptionUnconfigured(t *testing.T) {
	r, _ := newTestOpenRouterRouter(t, false)

	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/api/v1/user/openrouter-key", nil))
	if w.Code != http.StatusServiceUnavailable {
		t.Fatalf("GET status without master key = %d, want 503", w.Code)
	}
}
