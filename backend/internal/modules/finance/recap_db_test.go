package finance

import (
	"errors"
	"os"
	"reflect"
	"testing"
	"time"

	domain "rantauplus/backend/internal/domain/finance"
)

// The recap reads the last 7 days of the active period, keeps obligation
// payments and income apart, and never shows another user's data.
func TestSpendingRecapForAccount(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	ctx := t.Context()
	db := financeTestDB(t, dsn)
	const today = "2026-11-11" // createPeriod runs from 2026-11-02, so the window starts 2026-11-05.
	setup := NewSetupService(db)
	setup.now = func() time.Time { return time.Date(2026, 11, 11, 3, 0, 0, 0, time.UTC) } // 10.00 WIB.
	transactions := NewTransactionService(db)

	owner := createFinanceUser(t, db, "rekap-pemilik@example.test")
	other := createFinanceUser(t, db, "rekap-lain@example.test")
	empty := createFinanceUser(t, db, "rekap-kosong@example.test")
	createPeriod(t, db, owner)
	createPeriod(t, db, other)
	var ownCategory, otherCategory string
	if err := db.Raw(`INSERT INTO categories (user_id, name, type) VALUES (?::text::uuid, 'Kopi Senja', 'EXPENSE') RETURNING id::text`, owner).
		Row().Scan(&ownCategory); err != nil {
		t.Fatal(err)
	}
	if err := db.Raw(`INSERT INTO categories (user_id, name, type) VALUES (?::text::uuid, 'Rahasia', 'EXPENSE') RETURNING id::text`, other).
		Row().Scan(&otherCategory); err != nil {
		t.Fatal(err)
	}
	categories, err := transactions.categories(ctx, owner)
	if err != nil {
		t.Fatal(err)
	}
	ids := map[string]string{}
	for _, item := range categories {
		ids[item.Type+"/"+item.Name] = item.ID
	}
	food, ride := ids["EXPENSE/Makanan & Minuman"], ids["EXPENSE/Transportasi"]
	coffee := "Kopi"
	var recorded []string
	for _, input := range []transactionInput{
		{Type: "EXPENSE", Amount: 99_000, CategoryID: food, Date: "2026-11-04"}, // Before the window.
		{Type: "EXPENSE", Amount: 20_000, CategoryID: food, Date: "2026-11-05"},
		{Type: "EXPENSE", Amount: 15_000, CategoryID: ride, Date: "2026-11-08"},
		{Type: "EXPENSE", Amount: 25_000, CategoryID: food, Date: today, Note: &coffee},
		{Type: "INCOME", Amount: 500_000, CategoryID: ids["INCOME/Beasiswa"], Date: today},
	} {
		saved, err := transactions.record(ctx, owner, today, input)
		if err != nil {
			t.Fatal(err)
		}
		recorded = append(recorded, saved.Transaction.ID)
	}
	obligations := NewObligationService(db)
	bill, err := obligations.create(ctx, owner, today, obligationInput{Name: "Pulsa", Amount: 300_000, DueDate: "2026-11-20"})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := obligations.pay(ctx, owner, today, bill.Obligation.ID); err != nil {
		t.Fatal(err)
	}
	if _, err := transactions.record(ctx, other, today, transactionInput{Type: "EXPENSE", Amount: 77_000, CategoryID: food, Date: today}); err != nil {
		t.Fatal(err)
	}
	// Raw SQL: record() cannot store a private category yet, because GORM skips
	// the false CategoryIsShared and the column default true applies.
	if err := db.Exec(`INSERT INTO transactions (user_id, period_id, category_id, category_is_shared, type, amount, transaction_date)
		SELECT ?::text::uuid, id, ?::text::uuid, false, 'EXPENSE', 5000, ?::date FROM financial_periods WHERE user_id = ?::text::uuid`,
		other, otherCategory, today, other).Error; err != nil {
		t.Fatal(err)
	}

	before := savingsDatabaseSnapshot(t, db)
	recap, err := setup.SpendingRecapForAccount(ctx, owner, "Asia/Jakarta", "")
	if err != nil {
		t.Fatal(err)
	}
	if recap == nil || recap.From != "2026-11-05" || recap.To != today || recap.Days != 7 || recap.TotalExpense != 60_000 ||
		recap.TransactionCount != 3 || recap.DailyAverage != 8_571 || recap.ObligationTotal != 300_000 || recap.Category != nil {
		t.Fatalf("rekap tidak sesuai: %+v", recap)
	}
	wantCategories := []domain.CategorySpending{
		{ID: food, Name: "Makanan & Minuman", Amount: 45_000, Count: 2},
		{ID: ride, Name: "Transportasi", Amount: 15_000, Count: 1},
	}
	if !reflect.DeepEqual(recap.Categories, wantCategories) {
		t.Fatalf("kategori = %+v", recap.Categories)
	}
	var recent []string
	for _, item := range recap.Recent {
		recent = append(recent, item.ID)
	}
	if !reflect.DeepEqual(recent, []string{recorded[3], recorded[2], recorded[1]}) {
		t.Fatalf("transaksi terbaru = %v, dicatat %v", recent, recorded)
	}
	if first := recap.Recent[0]; first.Title != "Kopi" || first.Note == nil || first.Category.Name != "Makanan & Minuman" || first.Type != "EXPENSE" {
		t.Fatalf("transaksi pertama = %+v", first)
	}

	foodRecap, err := setup.SpendingRecapForAccount(ctx, owner, "Asia/Jakarta", "makan")
	if err != nil || foodRecap.Category == nil || foodRecap.Category.ID != food || foodRecap.TotalExpense != 45_000 ||
		foodRecap.ObligationTotal != 0 || len(foodRecap.Recent) != 2 {
		t.Fatalf("rekap kategori = %+v, %v", foodRecap, err)
	}
	own, err := setup.SpendingRecapForAccount(ctx, owner, "Asia/Jakarta", "Kopi Senja")
	if err != nil || own.Category == nil || own.Category.ID != ownCategory || own.TotalExpense != 0 {
		t.Fatalf("kategori sendiri = %+v, %v", own, err)
	}
	if _, err := setup.SpendingRecapForAccount(ctx, owner, "Asia/Jakarta", "Rahasia"); !errors.Is(err, domain.ErrUnknownCategory) {
		t.Fatalf("kategori milik akun lain harus ditolak: %v", err)
	}
	if result, err := setup.SpendingRecapForAccount(ctx, empty, "Asia/Jakarta", ""); err != nil || result != nil {
		t.Fatalf("tanpa periode aktif = %+v, %v", result, err)
	}
	if !reflect.DeepEqual(before, savingsDatabaseSnapshot(t, db)) {
		t.Fatal("membaca rekap mengubah data")
	}
}
