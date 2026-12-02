package handlers

import (
	"context"
	"errors"
	"io"
	"log"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"
	"github.com/yafetfaf07/personal_prod.git/internal/application/dtos"
	focususecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/focus"
	"github.com/yafetfaf07/personal_prod.git/internal/infrastructure/http/middleware"
)

type FocusHandler struct {
	focusService *focususecase.FocusService
}

func NewFocusHandler(focusService *focususecase.FocusService) *FocusHandler {
	return &FocusHandler{focusService: focusService}
}

func (h *FocusHandler) StartHandler() gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		var req dtos.StartFocusRequest
		if err := c.ShouldBindBodyWithJSON(&req); err != nil && !errors.Is(err, io.EOF) {
			c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			return
		}

		res, err := h.focusService.Start(ctx, &req, c.GetString("user_id"))
		if err != nil {
			writeFocusError(c, err)
			return
		}
		c.JSON(http.StatusCreated, res)
	}
}

func (h *FocusHandler) GetActiveHandler() gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		res, err := h.focusService.GetActive(ctx, c.GetString("user_id"))
		if err != nil {
			if errors.Is(err, focususecase.ErrSessionNotFound) {
				c.JSON(http.StatusOK, gin.H{"active": nil})
				return
			}
			writeFocusError(c, err)
			return
		}
		c.JSON(http.StatusOK, gin.H{"active": res})
	}
}

func (h *FocusHandler) PauseHandler() gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		res, err := h.focusService.Pause(ctx, c.Param("id"), c.GetString("user_id"))
		if err != nil {
			writeFocusError(c, err)
			return
		}
		c.JSON(http.StatusOK, res)
	}
}

func (h *FocusHandler) ResumeHandler() gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		res, err := h.focusService.Resume(ctx, c.Param("id"), c.GetString("user_id"))
		if err != nil {
			writeFocusError(c, err)
			return
		}
		c.JSON(http.StatusOK, res)
	}
}

func (h *FocusHandler) FinishHandler(redisClient *redis.Client) gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		var req dtos.FinishFocusRequest
		if err := c.ShouldBindBodyWithJSON(&req); err != nil && !errors.Is(err, io.EOF) {
			c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			return
		}

		userID := c.GetString("user_id")
		res, err := h.focusService.Finish(ctx, c.Param("id"), userID, &req)
		if err != nil {
			writeFocusError(c, err)
			return
		}
		invalidateInsightsCache(ctx, redisClient, userID)
		c.JSON(http.StatusOK, res)
	}
}

func (h *FocusHandler) AbandonHandler(redisClient *redis.Client) gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		userID := c.GetString("user_id")
		res, err := h.focusService.Abandon(ctx, c.Param("id"), userID)
		if err != nil {
			writeFocusError(c, err)
			return
		}
		invalidateInsightsCache(ctx, redisClient, userID)
		c.JSON(http.StatusOK, res)
	}
}

func writeFocusError(c *gin.Context, err error) {
	switch {
	case errors.Is(err, focususecase.ErrActiveSessionExists):
		c.JSON(http.StatusConflict, gin.H{"error": err.Error()})
	case errors.Is(err, focususecase.ErrInvalidID), errors.Is(err, focususecase.ErrInvalidTransition):
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
	case errors.Is(err, focususecase.ErrSessionForbidden), errors.Is(err, focususecase.ErrTargetForbidden):
		c.JSON(http.StatusForbidden, gin.H{"error": err.Error()})
	case errors.Is(err, focususecase.ErrSessionNotFound), errors.Is(err, focususecase.ErrTargetNotFound):
		c.JSON(http.StatusNotFound, gin.H{"error": err.Error()})
	default:
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
	}
}

func invalidateInsightsCache(ctx context.Context, redisClient *redis.Client, userID string) {
	if redisClient == nil {
		return
	}
	if err := redisClient.Del(ctx, middleware.CacheKey(userID, insightsWeeklyCachePath)).Err(); err != nil {
		log.Printf("failed to invalidate insights cache: %v", err)
	}
}
