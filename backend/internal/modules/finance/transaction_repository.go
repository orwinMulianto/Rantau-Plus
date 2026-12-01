package finance

import (
	"errors"
	"strings"

	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"rantauplus/backend/database/entities"
)

// listCategories returns shared categories and the user's own: expenses first,
// then alphabetically, with "Lainnya" last per type.
func listCategories(db *gorm.DB, userID string) ([]categoryItem, error) {
	items := []categoryItem{}
	err := db.Raw(`SELECT id::text AS id, name, type, user_id IS NULL AS is_default FROM categories
		WHERE user_id IS NULL OR user_id = ?::text::uuid
		ORDER BY type = 'INCOME', lower(name) = 'lainnya', lower(name)`, userID).Scan(&items).Error
	return items, err
}

// findCategory returns the category only when the user may use it for this type.
func findCategory(db *gorm.DB, userID, categoryID, kind string) (*categoryItem, error) {
	var item categoryItem
	err := db.Raw(`SELECT id::text AS id, name, type, user_id IS NULL AS is_default FROM categories
		WHERE id = ?::text::uuid AND type = ? AND (user_id IS NULL OR user_id = ?::text::uuid)`,
		categoryID, kind, userID).Take(&item).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, nil
	}
	return &item, err
}

func insertTransaction(db *gorm.DB, userID, periodID string, draft transactionInput, category categoryItem) (transactionItem, error) {
	row := entities.Transaction{
		Type: entities.TransactionType(draft.Type), Amount: draft.Amount,
		TransactionDate: setupDate(draft.Date), Note: draft.Note, CategoryIsShared: category.IsDefault,
	}
	if err := row.UserID.Scan(userID); err != nil {
		return transactionItem{}, err
	}
	if err := row.PeriodID.Scan(periodID); err != nil {
		return transactionItem{}, err
	}
	if err := row.CategoryID.Scan(category.ID); err != nil {
		return transactionItem{}, err
	}
	// CategoryIsShared feeds the generated ownership column, which the database
	// checks against the category, so a private category of another user is rejected.
	if err := db.Create(&row).Error; err != nil {
		return transactionItem{}, err
	}
	return transactionItem{
		ID: row.ID.String(), Type: draft.Type, Amount: draft.Amount, Date: draft.Date, Note: draft.Note,
		Title: transactionTitle(draft.Note, category.Name), Category: transactionCategory{ID: category.ID, Name: category.Name},
	}, nil
}

// escapeLike makes user text match literally inside ILIKE.
func escapeLike(value string) string {
	return strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`).Replace(value)
}

// transactionRow is a stored transaction with its category and payment status.
type transactionRow struct {
	ID, PeriodID, Type, Date, CategoryID, CategoryName string
	Amount                                             int64
	Note                                               *string
	ObligationPayment                                  bool
}

func (row transactionRow) item() transactionItem {
	return transactionItem{
		ID: row.ID, Type: row.Type, Amount: row.Amount, Date: row.Date, Note: row.Note,
		Title:             transactionTitle(row.Note, row.CategoryName),
		Category:          transactionCategory{ID: row.CategoryID, Name: row.CategoryName},
		ObligationPayment: row.ObligationPayment,
	}
}

// userTransactions selects the user's transactions as transactionRow.
func userTransactions(db *gorm.DB, userID string) *gorm.DB {
	return db.Table("transactions AS txn").
		Joins("JOIN categories AS category ON category.id = txn.category_id").
		Where("txn.user_id = ?::text::uuid", userID).
		Select(`txn.id::text AS id, txn.period_id::text AS period_id, txn.type,
			to_char(txn.transaction_date, 'YYYY-MM-DD') AS date,
			category.id::text AS category_id, category.name AS category_name, txn.amount, txn.note,
			EXISTS (SELECT 1 FROM obligations AS paid
				WHERE paid.user_id = txn.user_id AND paid.paid_transaction_id = txn.id) AS obligation_payment`)
}

// lockTransaction reads one of the user's transactions and locks it until the
// database transaction ends, or returns nil when the user has no such row.
// The lock also makes a concurrent obligation payment wait for a delete.
func lockTransaction(db *gorm.DB, userID, id string) (*transactionRow, error) {
	var rows []transactionRow
	err := userTransactions(db, userID).Where("txn.id = ?::text::uuid", id).
		Clauses(clause.Locking{Strength: "UPDATE", Table: clause.Table{Name: "txn"}}).Scan(&rows).Error
	if err != nil || len(rows) == 0 {
		return nil, err
	}
	return &rows[0], nil
}

func updateTransaction(db *gorm.DB, userID, id string, draft transactionInput, category categoryItem) error {
	return db.Model(&entities.Transaction{}).Where("id = ?::text::uuid AND user_id = ?::text::uuid", id, userID).
		Updates(map[string]any{
			"type": draft.Type, "amount": draft.Amount, "category_id": gorm.Expr("?::text::uuid", category.ID),
			"category_is_shared": category.IsDefault, "transaction_date": setupDate(draft.Date), "note": draft.Note,
		}).Error
}

func deleteTransaction(db *gorm.DB, userID, id string) error {
	return db.Where("id = ?::text::uuid AND user_id = ?::text::uuid", id, userID).Delete(&entities.Transaction{}).Error
}

// listTransactions returns up to limit transactions of the period, newest first.
func listTransactions(db *gorm.DB, userID, periodID string, filter transactionFilter, limit int) ([]transactionItem, error) {
	query := userTransactions(db, userID).Where("txn.period_id = ?::text::uuid", periodID)
	if filter.Type != "" {
		query = query.Where("txn.type = ?", filter.Type)
	}
	if filter.CategoryID != "" {
		query = query.Where("txn.category_id = ?::text::uuid", filter.CategoryID)
	}
	if filter.Text != "" {
		pattern := "%" + escapeLike(filter.Text) + "%"
		amount := int64(-1) // Amounts are always positive, so -1 never matches.
		if filter.Amount != nil {
			amount = *filter.Amount
		}
		query = query.Where("txn.note ILIKE ? OR category.name ILIKE ? OR txn.amount = ?", pattern, pattern, amount)
	}
	var rows []transactionRow
	err := query.Order("txn.transaction_date DESC, txn.created_at DESC, txn.id DESC").
		Offset((filter.Page - 1) * transactionPageSize).Limit(limit).Scan(&rows).Error
	items := make([]transactionItem, 0, len(rows))
	for _, row := range rows {
		items = append(items, row.item())
	}
	return items, err
}
