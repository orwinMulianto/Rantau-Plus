package food

import (
	"github.com/gin-gonic/gin"
	"rantauplus/backend/internal/modules/auth"
)

func RegisterRoutes(api *gin.RouterGroup, sessions *auth.Service, service *Service) {
	group := api.Group("/food/recommendations", func(c *gin.Context) {
		c.Header("Cache-Control", "no-store")
		c.Next()
	})
	group.GET("", sessions.RequireSession, func(c *gin.Context) { searchHandler(c, service) })
}
