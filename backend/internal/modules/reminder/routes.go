package reminder

import (
	"context"
	"errors"
	"net/http"

	"github.com/gin-gonic/gin"
	"rantauplus/backend/internal/modules/auth"
)

func RegisterRoutes(api *gin.RouterGroup, sessions *auth.Service, service *Service) {
	group := api.Group("/reminders", func(c *gin.Context) { c.Header("Cache-Control", "no-store"); c.Next() }, sessions.RequireSession)
	group.GET("", func(c *gin.Context) {
		identity, ok := identity(c)
		if !ok {
			return
		}
		input, err := parseList(c.Request.URL.RawQuery, identity.Account.ID)
		if err != nil {
			fail(c, errInvalid, "INVALID_REMINDER_QUERY")
			return
		}
		page, err := service.list(c.Request.Context(), identity.Account.ID, input)
		if err != nil {
			fail(c, err, "INVALID_REMINDER_QUERY")
			return
		}
		c.JSON(http.StatusOK, gin.H{"data": page})
	})
	group.POST("", func(c *gin.Context) {
		identity, ok := identity(c)
		if !ok {
			return
		}
		key := c.Request.Header.Values("Idempotency-Key")
		if len(key) != 1 || !validUUID(key[0]) || c.ContentType() != "application/json" {
			fail(c, errInvalid, "")
			return
		}
		c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, 4096)
		input, err := decodeCreate(c.Request.Body)
		if err != nil {
			fail(c, err, "")
			return
		}
		result, created, err := service.create(c.Request.Context(), identity.Account.ID, identity.Account.Timezone, key[0], input)
		if err != nil {
			fail(c, err, "")
			return
		}
		status := http.StatusOK
		if created {
			status = http.StatusCreated
		}
		c.JSON(status, gin.H{"data": gin.H{"reminder": result}})
	})
	group.POST("/:id/complete", func(c *gin.Context) {
		identity, ok := identity(c)
		if !ok {
			return
		}
		result, err := service.complete(c.Request.Context(), identity.Account.ID, c.Param("id"))
		if err != nil {
			fail(c, err, "")
			return
		}
		c.JSON(http.StatusOK, gin.H{"data": gin.H{"reminder": result}})
	})
	group.DELETE("/:id", func(c *gin.Context) {
		identity, ok := identity(c)
		if !ok {
			return
		}
		if err := service.remove(c.Request.Context(), identity.Account.ID, c.Param("id")); err != nil {
			fail(c, err, "")
			return
		}
		c.Status(http.StatusNoContent)
	})
}

func identity(c *gin.Context) (auth.Identity, bool) {
	id, ok := auth.SessionIdentity(c)
	if !ok || !validUUID(id.Account.ID) {
		c.Header("WWW-Authenticate", "Bearer")
		c.JSON(http.StatusUnauthorized, gin.H{"error": gin.H{"code": "INVALID_SESSION", "message": "Sesi tidak valid atau sudah berakhir."}})
		return auth.Identity{}, false
	}
	return id, true
}

func fail(c *gin.Context, err error, invalidCode string) {
	status, code, message := http.StatusInternalServerError, "REMINDER_ERROR", "Pengingat gagal diproses. Coba lagi nanti."
	switch {
	case errors.Is(err, errInvalid):
		if invalidCode == "" {
			invalidCode = "INVALID_REMINDER"
		}
		status, code, message = http.StatusBadRequest, invalidCode, "Periksa kembali judul, kategori, waktu, dan data pengingat."
	case errors.Is(err, errNotFound):
		status, code, message = http.StatusNotFound, "REMINDER_NOT_FOUND", "Pengingat tidak ditemukan."
	case errors.Is(err, errConflict):
		status, code, message = http.StatusConflict, "IDEMPOTENCY_CONFLICT", "Key permintaan sudah digunakan dengan isi lain atau pengingat yang dihapus."
	case errors.Is(err, context.Canceled):
		status, code, message = http.StatusRequestTimeout, "REMINDER_CANCELLED", "Permintaan pengingat dibatalkan."
	case errors.Is(err, context.DeadlineExceeded):
		status, code, message = http.StatusGatewayTimeout, "REMINDER_TIMEOUT", "Permintaan pengingat melewati batas waktu."
	}
	c.JSON(status, gin.H{"error": gin.H{"code": code, "message": message}})
}
