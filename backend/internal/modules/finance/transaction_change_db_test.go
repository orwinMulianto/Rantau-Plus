package finance

import (
	"errors"
	"os"
	"testing"
)

// Changing or deleting a transaction must refresh the summary, stay within the
// user's active period, and protect obligation payments.
func TestUpdateAndDeleteTransactions(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	ctx := t.Context()
	db := financeTestDB(t, dsn)
	service := NewTransactionService(db)
	const today = "2026-11-11"

	owner := createFinanceUser(t, db, "ubah@example.test")
	other := createFinanceUser(t, db, "orang-lain@example.test")
	periodID := createPeriod(t, db, owner)
	createPeriod(t, db, other)
	categories, err := service.categories(ctx, owner)
	if err != nil {
		t.Fatal(err)
	}
	ids := map[string]string{}
	for _, category := range categories {
		ids[category.Type+"/"+category.Name] = category.ID
	}

	lunch := "Makan siang"
	saved, err := service.record(ctx, owner, today, transactionInput{Type: "EXPENSE", Amount: 25_000, CategoryID: ids["EXPENSE/Makanan & Minuman"], Note: &lunch})
	if err != nil {
		t.Fatal(err)
	}
	id := saved.Transaction.ID

	amount := int64(30_000)
	changed, err := service.update(ctx, owner, today, id, transactionPatch{Amount: &amount})
	if err != nil || changed.Transaction.Amount != 30_000 || changed.Transaction.Title != lunch ||
		// Limit: (2.300.000 opening − 150.000 reserve) / 20 days = 107.500.
		changed.Summary == nil || changed.Summary.SpentToday != 30_000 || changed.Summary.RemainingToday != 77_500 {
		t.Fatalf("amount change not reflected: %+v, %+v, %v", changed.Transaction, changed.Summary, err)
	}
	empty := ""
	changed, err = service.update(ctx, owner, today, id, transactionPatch{Note: optionalString{Set: true, Value: &empty}})
	if err != nil || changed.Transaction.Note != nil || changed.Transaction.Title != "Makanan & Minuman" || changed.Transaction.Amount != 30_000 {
		t.Fatalf("clearing the note must keep other fields: %+v, %v", changed.Transaction, err)
	}

	income, future, early, blank := "INCOME", "2026-11-12", "2026-11-01", ""
	var invalid transactionValidation
	for name, patch := range map[string]transactionPatch{
		"type without matching category": {Type: &income},
		"future date":                    {Date: &future},
		"date before the period":         {Date: &early},
		"blank date":                     {Date: &blank},
	} {
		if _, err := service.update(ctx, owner, today, id, patch); !errors.As(err, &invalid) {
			t.Errorf("%s must be rejected, got %v", name, err)
		}
	}
	scholarship := ids["INCOME/Beasiswa"]
	changed, err = service.update(ctx, owner, today, id, transactionPatch{Type: &income, CategoryID: &scholarship})
	if err != nil || changed.Transaction.Type != "INCOME" || changed.Summary.SpentToday != 0 || changed.Summary.PeriodFunds != 2_330_000 {
		t.Fatalf("type change not reflected: %+v, %+v, %v", changed.Transaction, changed.Summary, err)
	}

	if _, err := service.update(ctx, other, today, id, transactionPatch{Amount: &amount}); !errors.Is(err, errTransactionNotFound) {
		t.Errorf("another user changed the transaction: %v", err)
	}
	if _, err := service.remove(ctx, other, today, id); !errors.Is(err, errTransactionNotFound) {
		t.Errorf("another user deleted the transaction: %v", err)
	}
	if _, err := service.update(ctx, owner, today, "bukan-id", transactionPatch{}); !errors.Is(err, errTransactionNotFound) {
		t.Errorf("an invalid ID must be not found: %v", err)
	}

	payment, err := service.record(ctx, owner, today, transactionInput{Type: "EXPENSE", Amount: 250_000, CategoryID: ids["EXPENSE/Tagihan"]})
	if err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`INSERT INTO obligations (user_id, setup_period_id, name, amount, due_date, status, paid_at, paid_transaction_id)
		VALUES (?::text::uuid, ?::text::uuid, 'Kos', 250000, '2026-11-30', 'PAID', now(), ?::text::uuid)`,
		owner, periodID, payment.Transaction.ID).Error; err != nil {
		t.Fatal(err)
	}
	if _, err := service.update(ctx, owner, today, payment.Transaction.ID, transactionPatch{Amount: &amount}); !errors.Is(err, errObligationPayment) {
		t.Errorf("an obligation payment amount must stay fixed: %v", err)
	}
	kos := "Bayar kos November"
	changed, err = service.update(ctx, owner, today, payment.Transaction.ID, transactionPatch{Note: optionalString{Set: true, Value: &kos}})
	if err != nil || changed.Transaction.Title != kos || !changed.Transaction.ObligationPayment {
		t.Errorf("the note of an obligation payment must be editable: %+v, %v", changed.Transaction, err)
	}
	if _, err := service.remove(ctx, owner, today, payment.Transaction.ID); !errors.Is(err, errObligationPayment) {
		t.Errorf("an obligation payment must not be deleted: %v", err)
	}

	var oldPeriod, oldID string
	if err := db.Raw(`INSERT INTO financial_periods (user_id, start_date, next_income_date, opening_balance)
		VALUES (?::text::uuid, '2026-10-02', '2026-11-02', 500000) RETURNING id::text`, owner).Row().Scan(&oldPeriod); err != nil {
		t.Fatal(err)
	}
	if err := db.Raw(`INSERT INTO transactions (user_id, period_id, category_id, type, amount, transaction_date)
		VALUES (?::text::uuid, ?::text::uuid, ?::text::uuid, 'EXPENSE', 1000, '2026-10-10') RETURNING id::text`,
		owner, oldPeriod, ids["EXPENSE/Transportasi"]).Row().Scan(&oldID); err != nil {
		t.Fatal(err)
	}
	if _, err := service.update(ctx, owner, today, oldID, transactionPatch{Amount: &amount}); !errors.Is(err, errPeriodClosed) {
		t.Errorf("a transaction of an earlier period must not change: %v", err)
	}
	if _, err := service.remove(ctx, owner, today, oldID); !errors.Is(err, errPeriodClosed) {
		t.Errorf("a transaction of an earlier period must not be deleted: %v", err)
	}

	summary, err := service.remove(ctx, owner, today, id)
	if err != nil || summary == nil || summary.PeriodFunds != 2_300_000 {
		t.Fatalf("summary after delete: %+v, %v", summary, err)
	}
	if _, err := service.remove(ctx, owner, today, id); !errors.Is(err, errTransactionNotFound) {
		t.Errorf("a deleted transaction must be gone: %v", err)
	}
	page, err := service.list(ctx, owner, today, transactionFilter{Page: 1})
	if err != nil || len(page.Items) != 1 || page.Items[0].ID != payment.Transaction.ID {
		t.Fatalf("history after delete: %+v, %v", page.Items, err)
	}
}
