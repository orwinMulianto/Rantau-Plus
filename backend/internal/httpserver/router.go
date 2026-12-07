package httpserver

import (
	"context"
	"net/http"

	"github.com/gin-gonic/gin"

	"rantauplus/backend/internal/modules/assistant"
	"rantauplus/backend/internal/modules/auth"
	"rantauplus/backend/internal/modules/finance"
	"rantauplus/backend/internal/modules/food"
	"rantauplus/backend/internal/modules/reminder"
)

func New(demoEnabled bool, assistantService *assistant.Service, checkDatabase func(context.Context) error, authService *auth.Service, setupService *finance.SetupService, chatLimit assistant.ChatLimit, foodServices ...*food.Service) *gin.Engine {
	router := gin.New()
	_ = router.SetTrustedProxies(nil)
	router.Use(gin.Recovery())
	router.GET("/healthz", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"data": gin.H{"status": "ok"}})
	})
	router.GET("/readyz", readiness(checkDatabase))
	if authService != nil {
		api := router.Group("/api/v1")
		auth.RegisterRoutes(api, authService)
		foodService := food.NewService(nil, authService)
		if len(foodServices) > 0 && foodServices[0] != nil {
			foodService = foodServices[0]
		}
		food.RegisterRoutes(api, authService, foodService)
		if setupService != nil {
			finance.RegisterSetupRoutes(api, authService, setupService)
			assistant.RegisterPersonalRoutes(api, authService, assistantService, setupService, chatLimit)
		}
	}
	if demoEnabled {
		demoRoutes := router.Group("/api/v1/demo")
		finance.RegisterDemoRoutes(demoRoutes)
		if assistantService != nil {
			assistant.RegisterDemoRoutes(demoRoutes, assistantService)
		}
	}
	return router
}

// RegisterReminders keeps this optional module independent of financial setup
// and avoids changing New's signature alongside the separate food feature PR.
func RegisterReminders(router *gin.Engine, sessions *auth.Service, service *reminder.Service) {
	if sessions != nil {
		reminder.RegisterRoutes(router.Group("/api/v1"), sessions, service)
	}
}
