package finance

import (
	"time"

	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"rantauplus/backend/database/entities"
)

// userObligations selects the user's bills as obligationItem, with the date of
// the payment transaction for paid bills.
func userObligations(db *gorm.DB, userID string) *gorm.DB {
	return db.Table("obligations AS bill").
		Joins("LEFT JOIN transactions AS payment ON payment.user_id = bill.user_id AND payment.id = bill.paid_transaction_id").
		Where("bill.user_id = ?::text::uuid", userID).
		Select(`bill.id::text AS id, bill.name, bill.amount, to_char(bill.due_date, 'YYYY-MM-DD') AS due_date,
			bill.note, bill.frequency, bill.status, to_char(payment.transaction_date, 'YYYY-MM-DD') AS paid_date,
			bill.paid_transaction_id::text AS paid_transaction_id, bill.setup_period_id IS NOT NULL AS from_setup`)
}

// listObligations returns every unpaid bill by due date, then bills paid in
// the active period, most recent first.
func listObligations(db *gorm.DB, userID, periodID, status string) ([]obligationItem, error) {
	items := []obligationItem{}
	query := userObligations(db, userID).
		Where("(bill.status = 'PENDING' OR payment.period_id = NULLIF(?, '')::uuid)", periodID)
	if status != "" {
		query = query.Where("bill.status = ?", status)
	}
	err := query.Order(`bill.status = 'PAID', CASE WHEN bill.status = 'PENDING' THEN bill.due_date END,
		bill.paid_at DESC, bill.created_at, bill.id`).Scan(&items).Error
	return items, err
}

func lockObligation(db *gorm.DB, userID, id string) (*obligationItem, error) {
	var items []obligationItem
	err := userObligations(db, userID).Where("bill.id = ?::text::uuid", id).
		Clauses(clause.Locking{Strength: "UPDATE", Table: clause.Table{Name: "bill"}}).Scan(&items).Error
	if err != nil || len(items) == 0 {
		return nil, err
	}
	return &items[0], nil
}

func insertObligation(db *gorm.DB, userID string, draft obligationInput) (obligationItem, error) {
	row := entities.Obligation{Name: draft.Name, Amount: draft.Amount, DueDate: setupDate(draft.DueDate), Note: draft.Note, Frequency: draft.Frequency}
	if err := row.UserID.Scan(userID); err != nil {
		return obligationItem{}, err
	}
	if err := db.Create(&row).Error; err != nil {
		return obligationItem{}, err
	}
	return obligationItem{
		ID: row.ID.String(), Name: draft.Name, Amount: draft.Amount, DueDate: draft.DueDate,
		Note: draft.Note, Frequency: draft.Frequency, Status: string(entities.ObligationStatusPending),
	}, nil
}

func updateObligation(db *gorm.DB, userID, id string, draft obligationInput) error {
	return db.Model(&entities.Obligation{}).
		Where("id = ?::text::uuid AND user_id = ?::text::uuid AND status = 'PENDING'", id, userID).
		Updates(map[string]any{"name": draft.Name, "amount": draft.Amount, "due_date": setupDate(draft.DueDate),
			"note": draft.Note, "frequency": draft.Frequency}).Error
}

// markObligationPaid fails with errObligationPaid when the bill is no longer
// pending, which rolls back the payment transaction recorded before it.
func markObligationPaid(db *gorm.DB, userID, id, transactionID string) error {
	update := db.Model(&entities.Obligation{}).
		Where("id = ?::text::uuid AND user_id = ?::text::uuid AND status = 'PENDING'", id, userID).
		Updates(map[string]any{"status": entities.ObligationStatusPaid, "paid_at": time.Now(),
			"paid_transaction_id": gorm.Expr("?::text::uuid", transactionID)})
	if update.Error == nil && update.RowsAffected != 1 {
		return errObligationPaid
	}
	return update.Error
}

func deleteObligation(db *gorm.DB, userID, id string) error {
	return db.Where("id = ?::text::uuid AND user_id = ?::text::uuid", id, userID).Delete(&entities.Obligation{}).Error
}

// billCategory is the shared "Tagihan" expense category used for payments.
func billCategory(db *gorm.DB) (*categoryItem, error) {
	var item categoryItem
	err := db.Raw(`SELECT id::text AS id, name, type, true AS is_default FROM categories
		WHERE user_id IS NULL AND type = 'EXPENSE' AND lower(name) = 'tagihan'`).Take(&item).Error
	return &item, err
}
