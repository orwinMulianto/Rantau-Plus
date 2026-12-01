package finance

import (
	"fmt"
	"os"
	"strings"
	"testing"
	"time"

	"rantauplus/backend/database"
	"rantauplus/backend/database/entities"
)

// Migration 000005 must leave exactly one copy of each default category, keep
// the IDs of renamed categories, and stay safe when it runs again.
func TestMigrationSeedsDefaultCategories(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	ctx := t.Context()
	db := financeTestDB(t, dsn)

	want := map[string]string{
		"EXPENSE/Makanan & Minuman": "", "EXPENSE/Transportasi": "", "EXPENSE/Belanja Kebutuhan": "",
		"EXPENSE/Kos & Tempat Tinggal": "", "EXPENSE/Internet & Pulsa": "", "EXPENSE/Pendidikan": "",
		"EXPENSE/Hiburan": "", "EXPENSE/Tagihan": "", "EXPENSE/Lainnya": "",
		"INCOME/Kiriman Orang Tua": "", "INCOME/Beasiswa": "", "INCOME/Gaji/Part-time": "", "INCOME/Lainnya": "",
	}
	readDefaults := func() map[string]string {
		t.Helper()
		var rows []struct{ ID, Type, Name string }
		if err := db.Raw(`SELECT id::text AS id, type, name FROM categories WHERE user_id IS NULL`).Scan(&rows).Error; err != nil {
			t.Fatal(err)
		}
		found := make(map[string]string, len(rows))
		for _, row := range rows {
			found[row.Type+"/"+row.Name] = row.ID
		}
		return found
	}

	first := readDefaults()
	if len(first) != len(want) {
		t.Fatalf("expected %d default categories, got %d: %v", len(want), len(first), first)
	}
	for key := range want {
		if first[key] == "" {
			t.Errorf("default category %s is missing", key)
		}
	}

	// Simulate a database where the old name is still stored, then run 000005 again.
	if err := db.Exec(`UPDATE categories SET name = 'Makan' WHERE user_id IS NULL AND name = 'Makanan & Minuman'`).Error; err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`DELETE FROM schema_migrations WHERE version = '000005_transaction_categories'`).Error; err != nil {
		t.Fatal(err)
	}
	if _, err := database.Apply(ctx, db, false); err != nil {
		t.Fatal(err)
	}
	second := readDefaults()
	if len(second) != len(want) || second["EXPENSE/Makanan & Minuman"] != first["EXPENSE/Makanan & Minuman"] {
		t.Fatalf("rerun duplicated categories or replaced the renamed row: %v", second)
	}

	now := time.Now()
	user := entities.User{Name: "Kategori test", Email: "kategori@example.test", PasswordHash: "unused", EmailVerifiedAt: &now}
	if err := db.Create(&user).Error; err != nil {
		t.Fatal(err)
	}
	for days, valid := range map[int]bool{0: false, 1: true, 90: true, 91: false} {
		err := db.Exec(`INSERT INTO financial_periods (user_id, start_date, next_income_date, opening_balance, planning_days)
			VALUES (?::text::uuid, ?::date, '2027-06-01', 0, ?)`, user.ID.String(), fmt.Sprintf("2026-01-%02d", days%28+1), days).Error
		if valid && err != nil {
			t.Errorf("planning_days %d rejected: %v", days, err)
		}
		if !valid && (err == nil || !strings.Contains(err.Error(), "financial_periods_planning_days_check")) {
			t.Errorf("planning_days %d not rejected by its check: %v", days, err)
		}
	}
}
