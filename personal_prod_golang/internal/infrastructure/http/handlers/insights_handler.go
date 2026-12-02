package handlers

import (
	"context"
	"errors"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	insightsusecase "github.com/yafetfaf07/personal_prod.git/internal/application/usecases/insights"
)

type InsightsHandler struct {
	insightsService *insightsusecase.InsightsService
}

func NewInsightsHandler(insightsService *insightsusecase.InsightsService) *InsightsHandler {
	return &InsightsHandler{insightsService: insightsService}
}

func (h *InsightsHandler) GetWeeklyHandler() gin.HandlerFunc {
	return func(c *gin.Context) {
		ctx, cancel := context.WithTimeout(c.Request.Context(), 5*time.Second)
		defer cancel()

		userID := c.GetString("user_id")
		weekStart := c.Query("week_start")

		res, err := h.insightsService.GetWeeklyInsights(ctx, userID, weekStart)
		if err != nil {
			if errors.Is(err, insightsusecase.ErrInvalidUserID) || errors.Is(err, insightsusecase.ErrInvalidWeekArg) {
				c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
				return
			}
			c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
			return
		}
		c.JSON(http.StatusOK, res)
	}
}
