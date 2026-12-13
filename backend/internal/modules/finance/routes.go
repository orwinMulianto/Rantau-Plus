package finance

import (
	"github.com/gin-gonic/gin"

	"rantauplus/backend/internal/modules/auth"
)

func RegisterDemoRoutes(routes *gin.RouterGroup) {
	routes.GET("/finance/summary", getDemoSummary)
}

func RegisterSetupRoutes(api *gin.RouterGroup, sessions *auth.Service, setup *SetupService) {
	routes := api.Group("/finance", func(c *gin.Context) {
		c.Header("Cache-Control", "no-store")
		c.Next()
	}, sessions.RequireSession)
	routes.GET("/setup", setup.getSetup)
	routes.POST("/setup/preview", setup.previewSetup)
	routes.PUT("/setup", setup.saveSetup)
	routes.GET("/summary", setup.getSummary)
	routes.GET("/runway", setup.getRunway)
	routes.POST("/simulations/daily-spending", dailySpendingHandler(setup))

	transactions := NewTransactionService(setup.db)
	routes.GET("/categories", transactions.getCategories)
	routes.GET("/transactions", transactions.listTransactions)
	routes.POST("/transactions", transactions.createTransaction)
	routes.PATCH("/transactions/:id", transactions.updateTransaction)
	routes.DELETE("/transactions/:id", transactions.deleteTransaction)

	obligations := NewObligationService(setup.db)
	routes.GET("/obligations", obligations.listObligations)
	routes.POST("/obligations", obligations.createObligation)
	routes.PATCH("/obligations/:id", obligations.updateObligation)
	routes.DELETE("/obligations/:id", obligations.deleteObligation)
	routes.POST("/obligations/:id/pay", obligations.payObligation)
}
