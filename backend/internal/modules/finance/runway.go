package finance

import (
	"context"
	"database/sql"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"

	domain "rantauplus/backend/internal/domain/finance"
	"rantauplus/backend/internal/modules/auth"
)

// runway returns the Runway detail of the active period, or nil without one.
func (s *SetupService) runway(ctx context.Context, userID, today string) (*domain.Runway, error) {
	var result *domain.Runway
	// The summary and the daily rows must come from one snapshot so their totals match.
	err := s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		period, err := activePeriod(tx, userID, today)
		if err != nil || period == nil {
			return err
		}
		summary, err := periodSummary(tx, userID, today)
		if err != nil || summary == nil {
			return err
		}
		days, err := readDailySpending(tx, userID, period.ID.String(), today)
		if err != nil {
			return err
		}
		runway, err := domain.BuildRunway(*summary, days)
		if err != nil {
			return err
		}
		result = &runway
		return nil
	}, &sql.TxOptions{Isolation: sql.LevelRepeatableRead, ReadOnly: true})
	return result, err
}

// readDailySpending sums the period's expenses per day with the same filter as
// readTotals. ObligationAmount is the part that paid obligations.
func readDailySpending(db *gorm.DB, userID, periodID, today string) ([]domain.DaySpending, error) {
	days := []domain.DaySpending{}
	err := db.Raw(`
		SELECT to_char(txn.transaction_date, 'YYYY-MM-DD') AS date,
			SUM(txn.amount)::bigint AS amount,
			COALESCE(SUM(txn.amount) FILTER (WHERE EXISTS (SELECT 1 FROM obligations AS paid
				WHERE paid.user_id = txn.user_id AND paid.paid_transaction_id = txn.id)), 0)::bigint AS obligation_amount
		FROM transactions AS txn
		WHERE txn.user_id = ?::text::uuid AND txn.period_id = ?::text::uuid
		  AND txn.type = 'EXPENSE' AND txn.transaction_date <= ?::text::date
		GROUP BY txn.transaction_date
		ORDER BY txn.transaction_date`, userID, periodID, today).Scan(&days).Error
	return days, err
}

func (s *SetupService) getRunway(c *gin.Context) {
	identity, _ := auth.SessionIdentity(c)
	now := s.now
	if now == nil {
		now = time.Now
	}
	result, err := s.runway(c.Request.Context(), identity.Account.ID, userToday(now(), identity.Account.Timezone))
	switch {
	case err != nil:
		c.JSON(http.StatusInternalServerError, gin.H{"error": gin.H{"code": "RUNWAY_ERROR", "message": "Data runway gagal diproses."}})
	case result == nil:
		c.JSON(http.StatusConflict, gin.H{"error": gin.H{"code": "SETUP_REQUIRED", "message": "Atur keuangan periode ini terlebih dahulu untuk melihat runway."}})
	default:
		c.JSON(http.StatusOK, gin.H{"data": result})
	}
}
