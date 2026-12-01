package finance

import (
	"errors"
	"os"
	"testing"
	"time"

	"gorm.io/gorm"

	"rantauplus/backend/database/entities"
)

func createFinanceUser(t *testing.T, db *gorm.DB, email string) string {
	t.Helper()
	now := time.Now()
	user := entities.User{Name: "Transaksi test", Email: email, PasswordHash: "unused", EmailVerifiedAt: &now}
	if err := db.Create(&user).Error; err != nil {
		t.Fatal(err)
	}
	return user.ID.String()
}

func createPeriod(t *testing.T, db *gorm.DB, userID string) string {
	t.Helper()
	var id string
	if err := db.Raw(`INSERT INTO financial_periods (user_id, start_date, next_income_date, opening_balance, reserve_amount)
		VALUES (?::text::uuid, '2026-11-02', '2026-12-01', 2300000, 150000) RETURNING id::text`, userID).Row().Scan(&id); err != nil {
		t.Fatal(err)
	}
	return id
}

// Recording transactions must update the summary, keep the daily limit locked
// for the day, leave obligation payments out of spent_today, and keep each
// user's data and private categories separate.
func TestRecordAndListTransactions(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	ctx := t.Context()
	db := financeTestDB(t, dsn)
	service := NewTransactionService(db)
	const today = "2026-11-11"

	owner := createFinanceUser(t, db, "pemilik@example.test")
	other := createFinanceUser(t, db, "lain@example.test")
	periodID := createPeriod(t, db, owner)
	var obligationID string
	if err := db.Raw(`INSERT INTO obligations (user_id, setup_period_id, name, amount, due_date)
		VALUES (?::text::uuid, ?::text::uuid, 'Kos', 250000, '2026-11-30') RETURNING id::text`, owner, periodID).Row().Scan(&obligationID); err != nil {
		t.Fatal(err)
	}
	var otherCategory string
	if err := db.Raw(`INSERT INTO categories (user_id, name, type) VALUES (?::text::uuid, 'Rahasia', 'EXPENSE') RETURNING id::text`, other).
		Row().Scan(&otherCategory); err != nil {
		t.Fatal(err)
	}

	categories, err := service.categories(ctx, owner)
	if err != nil {
		t.Fatal(err)
	}
	ids := map[string]string{}
	for _, category := range categories {
		ids[category.Type+"/"+category.Name] = category.ID
		if category.ID == otherCategory {
			t.Fatal("private category of another user is listed")
		}
	}
	if len(categories) != 13 || categories[8].Name != "Lainnya" || categories[8].Type != "EXPENSE" {
		t.Fatalf("unexpected categories: %+v", categories)
	}

	if _, err := service.record(ctx, other, today, transactionInput{Type: "EXPENSE", Amount: 1, CategoryID: ids["EXPENSE/Transportasi"]}); !errors.Is(err, errSetupRequired) {
		t.Fatalf("recording without a period must need setup, got %v", err)
	}
	var invalid transactionValidation
	for name, input := range map[string]transactionInput{
		"category of another type":    {Type: "EXPENSE", Amount: 1, CategoryID: ids["INCOME/Beasiswa"]},
		"private category of another": {Type: "EXPENSE", Amount: 1, CategoryID: otherCategory},
		"before the period":           {Type: "EXPENSE", Amount: 1, CategoryID: ids["EXPENSE/Transportasi"], Date: "2026-11-01"},
	} {
		if _, err := service.record(ctx, owner, today, input); !errors.As(err, &invalid) {
			t.Errorf("%s must be rejected, got %v", name, err)
		}
	}

	lunch := "Makan siang"
	for _, input := range []transactionInput{
		{Type: "INCOME", Amount: 200_000, CategoryID: ids["INCOME/Kiriman Orang Tua"], Date: "2026-11-02"},
		{Type: "EXPENSE", Amount: 800_000, CategoryID: ids["EXPENSE/Transportasi"], Date: "2026-11-05"},
	} {
		if _, err := service.record(ctx, owner, today, input); err != nil {
			t.Fatal(err)
		}
	}
	saved, err := service.record(ctx, owner, today, transactionInput{Type: "EXPENSE", Amount: 25_000, CategoryID: ids["EXPENSE/Makanan & Minuman"], Note: &lunch})
	if err != nil {
		t.Fatal(err)
	}
	summary := saved.Summary
	if saved.Transaction.Title != lunch || saved.Transaction.Date != today || summary == nil ||
		summary.AvailableFunds != 1_275_000 || summary.DailyLimit != 65_000 || summary.SpentToday != 25_000 ||
		summary.RemainingToday != 40_000 || summary.SafeToSpendDaily != 63_750 {
		t.Fatalf("summary after recording does not match the design: %+v, %+v", saved.Transaction, summary)
	}

	payment, err := service.record(ctx, owner, today, transactionInput{Type: "EXPENSE", Amount: 250_000, CategoryID: ids["EXPENSE/Tagihan"]})
	if err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`UPDATE obligations SET status = 'PAID', paid_at = now(), paid_transaction_id = ?::text::uuid WHERE id = ?::text::uuid`,
		payment.Transaction.ID, obligationID).Error; err != nil {
		t.Fatal(err)
	}
	after, err := NewSetupService(db).summary(ctx, owner, today)
	if err != nil || after == nil || after.AvailableFunds != 1_275_000 || after.SpentToday != 25_000 || after.RemainingToday != 40_000 {
		t.Fatalf("an obligation payment must not reduce today's allowance: %+v, %v", after, err)
	}

	listed := func(userID string, filter transactionFilter) transactionPage {
		t.Helper()
		if filter.Page == 0 {
			filter.Page = 1
		}
		page, err := service.list(ctx, userID, today, filter)
		if err != nil {
			t.Fatal(err)
		}
		return page
	}
	all := listed(owner, transactionFilter{})
	if len(all.Items) != 4 || all.HasMore || all.Items[0].ID != payment.Transaction.ID || !all.Items[0].ObligationPayment ||
		all.Items[0].Title != "Tagihan" || all.Items[3].Type != "INCOME" {
		t.Fatalf("history must list newest first with obligation payments marked: %+v", all)
	}
	amount := int64(25_000)
	for name, check := range map[string]struct {
		filter transactionFilter
		want   string
	}{
		"type":          {transactionFilter{Type: "INCOME"}, "Kiriman Orang Tua"},
		"category":      {transactionFilter{CategoryID: ids["EXPENSE/Transportasi"]}, "Transportasi"},
		"note":          {transactionFilter{Text: "SIANG"}, lunch},
		"category name": {transactionFilter{Text: "transport"}, "Transportasi"},
		"amount":        {transactionFilter{Text: "Rp25.000", Amount: &amount}, lunch},
	} {
		page := listed(owner, check.filter)
		if len(page.Items) != 1 || page.Items[0].Title != check.want {
			t.Errorf("filter %s: %+v", name, page.Items)
		}
	}
	if page := listed(owner, transactionFilter{Text: "100%"}); len(page.Items) != 0 {
		t.Errorf("wildcards in the search must match literally: %+v", page.Items)
	}

	createPeriod(t, db, other)
	if page := listed(other, transactionFilter{}); len(page.Items) != 0 {
		t.Fatalf("another user sees foreign transactions: %+v", page.Items)
	}

	if err := db.Exec(`INSERT INTO transactions (user_id, period_id, category_id, type, amount, transaction_date)
		SELECT ?::text::uuid, ?::text::uuid, ?::text::uuid, 'EXPENSE', 1000, '2026-11-03' FROM generate_series(1, 50)`,
		owner, periodID, ids["EXPENSE/Transportasi"]).Error; err != nil {
		t.Fatal(err)
	}
	first, second := listed(owner, transactionFilter{}), listed(owner, transactionFilter{Page: 2})
	if len(first.Items) != 50 || !first.HasMore || len(second.Items) != 4 || second.HasMore || second.Items[3].Type != "INCOME" {
		t.Fatalf("pagination: page 1 has %d (more %v), page 2 has %d (more %v)",
			len(first.Items), first.HasMore, len(second.Items), second.HasMore)
	}
}
