package finance

import (
	"context"
	"encoding/json"
	"io"
	"net/http"

	"github.com/gin-gonic/gin"
	domain "rantauplus/backend/internal/domain/finance"
	"rantauplus/backend/internal/modules/auth"
)

type savingsSummaryReader interface {
	SummaryForAccount(context.Context, string, string) (*domain.Summary, error)
}

func dailySpendingHandler(reader savingsSummaryReader) gin.HandlerFunc {
	return func(c *gin.Context) {
		identity, ok := auth.SessionIdentity(c)
		if !ok || identity.Account.ID == "" {
			c.Header("WWW-Authenticate", "Bearer")
			savingsError(c, http.StatusUnauthorized, "INVALID_SESSION", "Sesi tidak valid atau sudah berakhir.")
			return
		}
		body := http.MaxBytesReader(c.Writer, c.Request.Body, 4096)
		defer body.Close()
		decoder := json.NewDecoder(body)
		// Exactly one case-sensitive key also rejects duplicate budget fields.
		start, startErr := decoder.Token()
		field, fieldErr := decoder.Token()
		var dailySpending int64
		valueErr := decoder.Decode(&dailySpending)
		end, endErr := decoder.Token()
		if c.ContentType() != "application/json" || startErr != nil || start != json.Delim('{') ||
			fieldErr != nil || field != "daily_spending" || valueErr != nil || dailySpending <= 0 ||
			endErr != nil || end != json.Delim('}') || decoder.Decode(new(any)) != io.EOF {
			savingsError(c, http.StatusBadRequest, "INVALID_SIMULATION", "Kirim daily_spending dalam rupiah bulat lebih dari nol dengan format JSON yang valid.")
			return
		}
		summary, err := reader.SummaryForAccount(c.Request.Context(), identity.Account.ID, identity.Account.Timezone)
		if err != nil {
			savingsError(c, http.StatusInternalServerError, "SIMULATION_ERROR", "Simulasi gagal diproses.")
			return
		}
		if summary == nil {
			savingsError(c, http.StatusConflict, "SETUP_REQUIRED", "Atur keuangan periode ini terlebih dahulu sebelum menjalankan simulasi.")
			return
		}
		result, err := domain.SimulateDailySpending(*summary, dailySpending)
		if err != nil {
			savingsError(c, http.StatusInternalServerError, "SIMULATION_ERROR", "Simulasi gagal diproses.")
			return
		}
		c.JSON(http.StatusOK, gin.H{"data": result})
	}
}

func savingsError(c *gin.Context, status int, code, message string) {
	c.JSON(status, gin.H{"error": gin.H{"code": code, "message": message}})
}
