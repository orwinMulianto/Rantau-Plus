package finance

import (
	"errors"
	"time"

	"github.com/jackc/pgx/v5/pgtype"
	"gorm.io/gorm"

	"rantauplus/backend/database/entities"
)

func activePeriod(db *gorm.DB, userID, today string) (*entities.FinancialPeriod, error) {
	var period entities.FinancialPeriod
	err := db.Where("user_id = ?::text::uuid AND start_date <= ?::text::date AND next_income_date > ?::text::date",
		userID, today, today).Order("start_date DESC").Take(&period).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, nil
	}
	return &period, err
}

// pendingSetupItems covers unpaid setup obligations from every period. Items
// left over from an earlier period still reduce available funds, so they must
// stay visible and editable in the next setup.
func pendingSetupItems(db *gorm.DB, userID string) *gorm.DB {
	return db.Model(&entities.Obligation{}).
		Where("user_id = ?::text::uuid AND setup_period_id IS NOT NULL AND status = ?",
			userID, entities.ObligationStatusPending)
}

func setupItems(db *gorm.DB, userID string) ([]setupObligation, error) {
	items := []setupObligation{}
	err := pendingSetupItems(db, userID).
		Select("id::text AS id, name, amount, to_char(due_date, 'YYYY-MM-DD') AS due_date").
		Order("created_at, id").Scan(&items).Error
	return items, err
}

type financeTotals struct {
	Income        int64
	Expenses      int64
	ExpensesToday int64
	Unpaid        int64
}

// readTotals sums the period's transactions and unpaid obligations due by next.
// With useDraft, the setup draft replaces every unpaid setup obligation, so
// those rows are left out here to avoid counting them twice. ExpensesToday
// leaves out obligation payments, whose funds were already set aside.
func readTotals(db *gorm.DB, userID, periodID, today, next string, useDraft bool) (financeTotals, error) {
	var totals financeTotals
	err := db.Raw(`
		SELECT
			COALESCE(SUM(txn.amount) FILTER (WHERE txn.type = 'INCOME'), 0)::bigint AS income,
			COALESCE(SUM(txn.amount) FILTER (WHERE txn.type = 'EXPENSE'), 0)::bigint AS expenses,
			COALESCE(SUM(txn.amount) FILTER (WHERE txn.type = 'EXPENSE' AND txn.transaction_date = ?::text::date
				AND NOT EXISTS (SELECT 1 FROM obligations AS paid
					WHERE paid.user_id = txn.user_id AND paid.paid_transaction_id = txn.id)), 0)::bigint AS expenses_today,
			(SELECT COALESCE(SUM(amount), 0)::bigint FROM obligations
			 WHERE user_id = ?::text::uuid AND status = 'PENDING' AND due_date <= ?::text::date
			   AND (NOT ? OR setup_period_id IS NULL)) AS unpaid
		FROM transactions AS txn WHERE txn.user_id = ?::text::uuid AND txn.period_id = NULLIF(?, '')::uuid
		  AND txn.transaction_date <= ?::text::date`,
		today, userID, next, useDraft, userID, periodID, today).
		Row().Scan(&totals.Income, &totals.Expenses, &totals.ExpensesToday, &totals.Unpaid)
	return totals, err
}

func setupDate(value string) pgtype.Date {
	date, _ := time.Parse(setupDateLayout, value)
	return pgtype.Date{Time: date, Valid: true}
}

func writePeriod(db *gorm.DB, userID, today string, period *entities.FinancialPeriod, draft setupInput) (string, error) {
	next := setupDate(draft.NextIncomeDate)
	if period == nil {
		period = &entities.FinancialPeriod{
			StartDate: setupDate(today), NextIncomeDate: next,
			OpeningBalance: draft.OpeningBalance, ReserveAmount: draft.ReserveAmount,
		}
		if err := period.UserID.Scan(userID); err != nil {
			return "", err
		}
		if err := db.Create(period).Error; err != nil {
			return "", err
		}
		return period.ID.String(), nil
	}
	err := db.Model(&entities.FinancialPeriod{}).
		Where("id = ?::text::uuid AND user_id = ?::text::uuid", period.ID.String(), userID).
		Updates(map[string]any{"opening_balance": draft.OpeningBalance, "reserve_amount": draft.ReserveAmount, "next_income_date": next}).Error
	return period.ID.String(), err
}

// writeSetupItems makes items the full list of unpaid setup obligations.
// Kept items from an earlier period move to periodID; omitted items are deleted.
func writeSetupItems(db *gorm.DB, userID, periodID string, items []setupObligation) error {
	previous, err := setupItems(db, userID)
	if err != nil {
		return err
	}
	claimed := make(map[string]bool)
	for _, item := range items {
		if item.ID != "" {
			claimed[item.ID] = true
		}
	}
	var keep []string
	for _, item := range items {
		if item.ID == "" {
			// An identical retry reuses the saved item when the first response was lost.
			for _, old := range previous {
				if !claimed[old.ID] && old.Name == item.Name && old.Amount == item.Amount && old.DueDate == item.DueDate {
					item.ID = old.ID
					claimed[old.ID] = true
					break
				}
			}
		}
		if item.ID != "" {
			update := pendingSetupItems(db, userID).Where("id = ?::text::uuid", item.ID).
				Updates(map[string]any{"name": item.Name, "amount": item.Amount, "due_date": setupDate(item.DueDate),
					"setup_period_id": gorm.Expr("?::text::uuid", periodID)})
			if update.Error != nil {
				return update.Error
			}
			if update.RowsAffected != 1 {
				return errSetupChanged
			}
		} else {
			row := entities.Obligation{Name: item.Name, Amount: item.Amount, DueDate: setupDate(item.DueDate)}
			if err := row.UserID.Scan(userID); err != nil {
				return err
			}
			if err := row.SetupPeriodID.Scan(periodID); err != nil {
				return err
			}
			if err := db.Create(&row).Error; err != nil {
				return err
			}
			item.ID = row.ID.String()
		}
		keep = append(keep, item.ID)
	}
	remove := pendingSetupItems(db, userID)
	if len(keep) > 0 {
		remove = remove.Where("id::text NOT IN ?", keep)
	}
	return remove.Delete(&entities.Obligation{}).Error
}
