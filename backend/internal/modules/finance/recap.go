package finance

import (
	"context"
	"database/sql"
	"slices"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"gorm.io/gorm"

	domain "rantauplus/backend/internal/domain/finance"
)

// SpendingRecapForAccount returns the spending recap of the last
// domain.RecapDays days of the active period, or nil without one. A non-empty
// category must name one of the user's expense categories, otherwise the error
// is domain.ErrUnknownCategory.
func (s *SetupService) SpendingRecapForAccount(ctx context.Context, accountID, timezone, category string) (*domain.Recap, error) {
	now := s.now
	if now == nil {
		now = time.Now
	}
	return s.recap(ctx, accountID, userToday(now(), timezone), category)
}

func (s *SetupService) recap(ctx context.Context, userID, today, category string) (*domain.Recap, error) {
	var result *domain.Recap
	err := s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		period, err := activePeriod(tx, userID, today)
		if err != nil || period == nil {
			return err
		}
		var chosen *domain.RecapCategory
		if strings.TrimSpace(category) != "" {
			items, err := listCategories(tx, userID)
			if err != nil {
				return err
			}
			item := matchExpenseCategory(items, category)
			if item == nil {
				return domain.ErrUnknownCategory
			}
			chosen = &domain.RecapCategory{ID: item.ID, Name: item.Name}
		}
		start := period.StartDate.Time.Format(setupDateLayout)
		from, err := domain.RecapStart(start, today)
		if err != nil {
			return err
		}
		expenses, err := readRecapExpenses(tx, userID, period.ID.String(), from, today, chosen)
		if err != nil {
			return err
		}
		recap, err := domain.BuildRecap(start, today, chosen, expenses)
		if err != nil {
			return err
		}
		result = &recap
		return nil
	}, &sql.TxOptions{Isolation: sql.LevelRepeatableRead, ReadOnly: true})
	return result, err
}

// readRecapExpenses lists the period's expenses from from through today,
// newest first, in the order of the transactions API.
func readRecapExpenses(db *gorm.DB, userID, periodID, from, today string, category *domain.RecapCategory) ([]domain.RecapTransaction, error) {
	query := userTransactions(db, userID).
		Where("txn.period_id = ?::text::uuid AND txn.type = 'EXPENSE'", periodID).
		Where("txn.transaction_date BETWEEN ?::text::date AND ?::text::date", from, today)
	if category != nil {
		query = query.Where("txn.category_id = ?::text::uuid", category.ID)
	}
	var rows []transactionRow
	if err := query.Order("txn.transaction_date DESC, txn.created_at DESC, txn.id DESC").Scan(&rows).Error; err != nil {
		return nil, err
	}
	expenses := make([]domain.RecapTransaction, len(rows))
	for i, row := range rows {
		item := row.item()
		expenses[i] = domain.RecapTransaction{
			ID: item.ID, Type: item.Type, Amount: item.Amount, Date: item.Date, Note: item.Note, Title: item.Title,
			Category:          domain.RecapCategory{ID: item.Category.ID, Name: item.Category.Name},
			ObligationPayment: item.ObligationPayment,
		}
	}
	return expenses, nil
}

// matchExpenseCategory finds the expense category the user named: the full
// name, one of its words ("pulsa"), or a start of at least 4 letters
// ("makan"). It returns nil when nothing or more than one category fits.
func matchExpenseCategory(items []categoryItem, query string) *categoryItem {
	query = strings.ToLower(strings.TrimSpace(query))
	if query == "" {
		return nil
	}
	var exact, partial []int
	for i, item := range items {
		if item.Type != "EXPENSE" {
			continue
		}
		name := strings.ToLower(item.Name)
		words := strings.FieldsFunc(name, func(r rune) bool { return !unicode.IsLetter(r) && !unicode.IsDigit(r) })
		switch {
		case name == query:
			exact = append(exact, i)
		case slices.Contains(words, query), utf8.RuneCountInString(query) >= 4 && strings.HasPrefix(name, query):
			partial = append(partial, i)
		}
	}
	switch {
	case len(exact) == 1:
		return &items[exact[0]]
	case len(exact) == 0 && len(partial) == 1:
		return &items[partial[0]]
	default:
		return nil
	}
}
