package assistant

import (
	"errors"
	"net/http"

	"github.com/gin-gonic/gin"

	"rantauplus/backend/internal/modules/auth"
)

func RegisterDemoRoutes(routes *gin.RouterGroup, service *Service) {
	routes.POST("/assistant/chat", service.postDemoChat)
}

func RegisterPersonalRoutes(api *gin.RouterGroup, sessions *auth.Service, guide *Service, reader FinanceReader, limit ChatLimit) {
	limit = limit.withDefaults()
	guard := &chatGuard{}
	routes := api.Group("/assistant", func(c *gin.Context) {
		c.Header("Cache-Control", "no-store")
		c.Next()
	}, sessions.RequireSession)
	routes.POST("/chat", func(c *gin.Context) {
		c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, 8192)
		var input struct {
			Message  string    `json:"message"`
			Location *Location `json:"location"`
		}
		if err := c.ShouldBindJSON(&input); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": gin.H{
				"code": "INVALID_JSON", "message": "Format JSON tidak valid.",
			}})
			return
		}
		identity, _ := auth.SessionIdentity(c)
		if !input.Location.valid() {
			c.JSON(http.StatusBadRequest, gin.H{"error": gin.H{"code": "INVALID_LOCATION", "message": "Koordinat lokasi tidak valid."}})
			return
		}
		// Reject invalid messages before they use the account's quota.
		if _, err := validateMessage(input.Message); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": gin.H{
				"code": "INVALID_MESSAGE", "message": "Isi pesan dengan 1-1000 karakter.",
			}})
			return
		}
		release, ok := guard.enter(identity.SessionID)
		if !ok {
			c.JSON(http.StatusTooManyRequests, gin.H{"error": gin.H{
				"code": "CHAT_BUSY", "message": "Pesan sebelumnya masih diproses. Tunggu sebentar.",
			}})
			return
		}
		defer release()
		if err := sessions.Allow(c.Request.Context(), "assistant-chat:user", identity.Account.ID, limit.Window, limit.Messages); err != nil {
			status, code, message := http.StatusInternalServerError, "CHAT_ERROR", "Pesan gagal diproses. Coba lagi."
			if errors.Is(err, auth.ErrRateLimited) {
				status, code, message = http.StatusTooManyRequests, "RATE_LIMITED", "Terlalu banyak pesan. Coba lagi beberapa menit lagi."
			}
			c.JSON(status, gin.H{"error": gin.H{"code": code, "message": message}})
			return
		}
		answer, err := guide.converse(c.Request.Context(), reader, identity.Account.ID, identity.SessionID, identity.Account.Timezone, input.Message, input.Location)
		switch {
		case errors.Is(err, errInvalidMessage):
			c.JSON(http.StatusBadRequest, gin.H{"error": gin.H{
				"code": "INVALID_MESSAGE", "message": "Isi pesan dengan 1-1000 karakter.",
			}})
		case errors.Is(err, errGuideUnavailable):
			c.JSON(http.StatusBadGateway, gin.H{"error": gin.H{
				"code": "GUIDE_UNAVAILABLE", "message": "Panduan sedang tidak tersedia. Coba lagi nanti.",
			}})
		case errors.Is(err, errModel):
			c.JSON(http.StatusBadGateway, gin.H{"error": gin.H{"code": "COMPANION_UNAVAILABLE", "message": "AI Companion sedang tidak tersedia. Coba lagi nanti."}})
		case err != nil:
			c.JSON(http.StatusInternalServerError, gin.H{"error": gin.H{
				"code": "SUMMARY_ERROR", "message": "Ringkasan keuangan gagal dimuat. Coba lagi.",
			}})
		default:
			c.JSON(http.StatusOK, gin.H{"data": answer})
		}
	})
}
