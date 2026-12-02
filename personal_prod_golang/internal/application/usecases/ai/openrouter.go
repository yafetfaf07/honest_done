package usecases

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net/http"
	"strings"
	"time"

	"github.com/yafetfaf07/personal_prod.git/internal/domain/interfaces"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/security"
	"gorm.io/gorm"
)

var (
	ErrEncryptionUnavailable = errors.New("OpenRouter key storage is not configured on the server")
	ErrInvalidProviderKey    = errors.New("enter a valid OpenRouter API key")
	ErrProviderKeyNotFound   = errors.New("no OpenRouter API key is configured")
	ErrInvalidAIRequest      = errors.New("invalid AI request")
	ErrOpenRouterUnavailable = errors.New("OpenRouter request failed; check your key, model, and account limits")
)

const (
	openRouterEndpoint = "https://openrouter.ai/api/v1/chat/completions"
	// DefaultTaskModel is DeepSeek's low-cost Chinese chat model alias on
	// OpenRouter, suited for structured JSON task and quiz generation.
	DefaultTaskModel   = "deepseek/deepseek-chat"
	maxMessages        = 20
	maxMessageChars    = 16000
	maxAIResponseBytes = 1 << 20
)

type ChatMessage struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

type ChatRequest struct {
	Model     string        `json:"model" binding:"required"`
	Messages  []ChatMessage `json:"messages" binding:"required,min=1"`
	MaxTokens int           `json:"max_tokens,omitempty"`
}

type ChatResponse struct {
	Content string `json:"content"`
	Model   string `json:"model"`
}

type OpenRouterService struct {
	userRepo   interfaces.IUserRepo
	encryptor  *security.SecretEncryptor
	httpClient *http.Client
}

func NewOpenRouterService(userRepo interfaces.IUserRepo, encryptor *security.SecretEncryptor) *OpenRouterService {
	return &OpenRouterService{
		userRepo:  userRepo,
		encryptor: encryptor,
		httpClient: &http.Client{
			Timeout: 45 * time.Second,
		},
	}
}

func (s *OpenRouterService) Configured(ctx context.Context, userID string) (bool, error) {
	if s.encryptor == nil {
		return false, ErrEncryptionUnavailable
	}
	encrypted, err := s.userRepo.GetEncryptedOpenRouterKey(ctx, userID)
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return false, nil
	}
	if err != nil {
		return false, err
	}
	return encrypted != "", nil
}

func (s *OpenRouterService) SaveKey(ctx context.Context, userID, apiKey string) error {
	if s.encryptor == nil {
		return ErrEncryptionUnavailable
	}
	apiKey = strings.TrimSpace(apiKey)
	if !strings.HasPrefix(apiKey, "sk-or-") || len(apiKey) > 512 || strings.ContainsAny(apiKey, "\r\n\x00") {
		return ErrInvalidProviderKey
	}
	ciphertext, err := s.encryptor.Encrypt(userID, []byte(apiKey))
	if err != nil {
		return err
	}
	return s.userRepo.SaveEncryptedOpenRouterKey(ctx, userID, ciphertext)
}

func (s *OpenRouterService) DeleteKey(ctx context.Context, userID string) error {
	if s.encryptor == nil {
		return ErrEncryptionUnavailable
	}
	err := s.userRepo.DeleteEncryptedOpenRouterKey(ctx, userID)
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil
	}
	return err
}

func (s *OpenRouterService) Chat(ctx context.Context, userID string, request ChatRequest) (*ChatResponse, error) {
	if s.encryptor == nil {
		return nil, ErrEncryptionUnavailable
	}
	if err := validateChatRequest(request); err != nil {
		return nil, err
	}

	encrypted, err := s.userRepo.GetEncryptedOpenRouterKey(ctx, userID)
	if err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return nil, ErrProviderKeyNotFound
		}
		return nil, err
	}
	if encrypted == "" {
		return nil, ErrProviderKeyNotFound
	}

	apiKey, err := s.encryptor.Decrypt(userID, encrypted)
	if err != nil {
		return nil, err
	}
	defer clear(apiKey)

	maxTokens := request.MaxTokens
	if maxTokens <= 0 {
		maxTokens = 1024
	}
	if maxTokens > 4096 {
		return nil, ErrInvalidAIRequest
	}
	body, err := json.Marshal(struct {
		Model     string        `json:"model"`
		Messages  []ChatMessage `json:"messages"`
		MaxTokens int           `json:"max_tokens"`
	}{request.Model, request.Messages, maxTokens})
	if err != nil {
		return nil, ErrInvalidAIRequest
	}

	httpRequest, err := http.NewRequestWithContext(ctx, http.MethodPost, openRouterEndpoint, bytes.NewReader(body))
	if err != nil {
		return nil, err
	}
	httpRequest.Header.Set("Authorization", "Bearer "+string(apiKey))
	httpRequest.Header.Set("Content-Type", "application/json")
	httpRequest.Header.Set("HTTP-Referer", "https://personal-prod.app")
	httpRequest.Header.Set("X-Title", "Personal Prod")

	response, err := s.httpClient.Do(httpRequest)
	if err != nil {
		log.Printf("openrouter transport error (model=%s): %v", request.Model, err)
		return nil, ErrOpenRouterUnavailable
	}
	defer response.Body.Close()
	if response.StatusCode < 200 || response.StatusCode >= 300 {
		errBody, _ := io.ReadAll(io.LimitReader(response.Body, 4096))
		var upstreamErr struct {
			Error struct {
				Message string `json:"message"`
			} `json:"error"`
		}
		_ = json.Unmarshal(errBody, &upstreamErr)
		msg := strings.TrimSpace(upstreamErr.Error.Message)
		log.Printf("openrouter error (model=%s status=%d): %s", request.Model, response.StatusCode, msg)
		if msg != "" {
			return nil, fmt.Errorf("%w (status %d: %s)", ErrOpenRouterUnavailable, response.StatusCode, msg)
		}
		return nil, fmt.Errorf("%w (status %d)", ErrOpenRouterUnavailable, response.StatusCode)
	}

	limited, err := io.ReadAll(io.LimitReader(response.Body, maxAIResponseBytes+1))
	if err != nil || len(limited) > maxAIResponseBytes {
		return nil, ErrOpenRouterUnavailable
	}
	var upstream struct {
		Model   string `json:"model"`
		Choices []struct {
			Message struct {
				Content string `json:"content"`
			} `json:"message"`
		} `json:"choices"`
	}
	if err := json.Unmarshal(limited, &upstream); err != nil {
		return nil, ErrOpenRouterUnavailable
	}
	if len(upstream.Choices) == 0 {
		return nil, ErrOpenRouterUnavailable
	}
	return &ChatResponse{
		Content: upstream.Choices[0].Message.Content,
		Model:   upstream.Model,
	}, nil
}

func validateChatRequest(request ChatRequest) error {
	if request.Model == "" || len(request.Model) > 128 || len(request.Messages) == 0 || len(request.Messages) > maxMessages {
		return ErrInvalidAIRequest
	}
	for _, message := range request.Messages {
		if message.Role != "system" && message.Role != "user" && message.Role != "assistant" {
			return ErrInvalidAIRequest
		}
		if strings.TrimSpace(message.Content) == "" || len(message.Content) > maxMessageChars {
			return ErrInvalidAIRequest
		}
	}
	if request.MaxTokens < 0 || request.MaxTokens > 4096 {
		return ErrInvalidAIRequest
	}
	return nil
}
