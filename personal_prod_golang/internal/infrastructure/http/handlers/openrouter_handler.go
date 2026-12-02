package handlers

import (
	"context"
	"errors"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	aiusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/ai"
)

type OpenRouterHandler struct {
	service *aiusecase.OpenRouterService
}

func NewOpenRouterHandler(service *aiusecase.OpenRouterService) *OpenRouterHandler {
	return &OpenRouterHandler{service: service}
}

// GetKeyStatus returns only whether a key is configured; it never returns any
// part of the encrypted or plaintext key.
func (h *OpenRouterHandler) GetKeyStatus() gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		configured, err := h.service.Configured(ctx, c.GetString("user_id"))
		if err != nil {
			writeOpenRouterError(c, err)
			return
		}
		c.JSON(http.StatusOK, gin.H{"configured": configured})
	}
}

func (h *OpenRouterHandler) SaveKey() gin.HandlerFunc {
	type saveKeyRequest struct {
		APIKey string `json:"api_key" binding:"required"`
	}
	return func(c *gin.Context) {
		c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, 4*1024)
		var request saveKeyRequest
		if err := c.ShouldBindJSON(&request); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "provide a valid OpenRouter API key"})
			return
		}

		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()
		if err := h.service.SaveKey(ctx, c.GetString("user_id"), request.APIKey); err != nil {
			writeOpenRouterError(c, err)
			return
		}
		c.JSON(http.StatusOK, gin.H{"configured": true})
	}
}

func (h *OpenRouterHandler) DeleteKey() gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()
		if err := h.service.DeleteKey(ctx, c.GetString("user_id")); err != nil {
			writeOpenRouterError(c, err)
			return
		}
		c.JSON(http.StatusOK, gin.H{"configured": false})
	}
}

func (h *OpenRouterHandler) Chat() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, 256*1024)
		var request aiusecase.ChatRequest
		if err := c.ShouldBindJSON(&request); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "provide a valid model and chat messages"})
			return
		}

		ctx, cancel := context.WithTimeout(c.Request.Context(), 50*time.Second)
		defer cancel()
		response, err := h.service.Chat(ctx, c.GetString("user_id"), request)
		if err != nil {
			writeOpenRouterError(c, err)
			return
		}
		c.JSON(http.StatusOK, response)
	}
}

func writeOpenRouterError(c *gin.Context, err error) {
	switch {
	case errors.Is(err, aiusecase.ErrEncryptionUnavailable):
		c.JSON(http.StatusServiceUnavailable, gin.H{"error": err.Error()})
	case errors.Is(err, aiusecase.ErrInvalidProviderKey), errors.Is(err, aiusecase.ErrInvalidAIRequest):
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
	case errors.Is(err, aiusecase.ErrProviderKeyNotFound):
		c.JSON(http.StatusPreconditionRequired, gin.H{"error": err.Error()})
	case errors.Is(err, aiusecase.ErrOpenRouterUnavailable):
		c.JSON(http.StatusBadGateway, gin.H{"error": err.Error()})
	default:
		// Do not return persistence or cryptographic internals to the client.
		c.JSON(http.StatusInternalServerError, gin.H{"error": "OpenRouter settings could not be updated"})
	}
}
