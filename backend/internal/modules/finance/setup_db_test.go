package finance

import (
	"context"
	"crypto/rand"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"

	"gorm.io/gorm"

	"rantauplus/backend/database"
	"rantauplus/backend/database/entities"
	"rantauplus/backend/database/postgres"
)

// An unpaid obligation from an earlier period must stay visible and editable
// in the next setup instead of silently reducing available funds.
func TestSetupCarriesOverUnpaidObligations(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	ctx := t.Context()
	db := financeTestDB(t, dsn)
	service := NewSetupService(db)

	now := time.Now()
	user := entities.User{Name: "Setup test", Email: "setup@example.test", PasswordHash: "unused", EmailVerifiedAt: &now}
	if err := db.Create(&user).Error; err != nil {
		t.Fatal(err)
	}
	userID := user.ID.String()
	var oldPeriod string
	if err := db.Raw(`INSERT INTO financial_periods (user_id, start_date, next_income_date, opening_balance, reserve_amount)
		VALUES (?::text::uuid, '2026-11-05', '2026-12-01', 1000000, 0) RETURNING id::text`, userID).Row().Scan(&oldPeriod); err != nil {
		t.Fatal(err)
	}
	var oldItem string
	if err := db.Raw(`INSERT INTO obligations (user_id, setup_period_id, name, amount, due_date)
		VALUES (?::text::uuid, ?::text::uuid, 'Kos lama', 100000, '2026-11-30') RETURNING id::text`, userID, oldPeriod).Row().Scan(&oldItem); err != nil {
		t.Fatal(err)
	}

	const today = "2026-12-05"
	loaded, err := service.load(ctx, userID, today)
	if err != nil || loaded.Setup != nil || len(loaded.CarryOver) != 1 || loaded.CarryOver[0].ID != oldItem {
		t.Fatalf("old obligation not offered for carry-over: %+v, %v", loaded, err)
	}

	draft := setupInput{OpeningBalance: 2_000_000, NextIncomeDate: "2026-12-31", ReserveAmount: 200_000}
	preview, err := service.preview(ctx, userID, today, draft)
	if err != nil || preview.AvailableFunds != 1_800_000 {
		t.Fatalf("dropped obligation still counted in preview: %+v, %v", preview, err)
	}

	draft.Obligations = []setupObligation{
		{ID: oldItem, Name: "Kos lama", Amount: 100_000, DueDate: "2026-11-30"},
		{Name: "Internet", Amount: 50_000},
	}
	preview, err = service.preview(ctx, userID, today, draft)
	if err != nil || preview.AvailableFunds != 1_650_000 {
		t.Fatalf("kept obligation counted wrongly in preview: %+v, %v", preview, err)
	}
	saved, err := service.save(ctx, userID, today, draft)
	if err != nil || saved.AvailableFunds != 1_650_000 {
		t.Fatalf("unexpected save result: %+v, %v", saved, err)
	}
	summary, err := service.summary(ctx, userID, today)
	if err != nil || summary == nil || summary.AvailableFunds != 1_650_000 || summary.UnpaidObligations != 150_000 {
		t.Fatalf("summary after carry-over: %+v, %v", summary, err)
	}
	loaded, err = service.load(ctx, userID, today)
	if err != nil || loaded.Setup == nil || len(loaded.Setup.Obligations) != 2 || len(loaded.CarryOver) != 0 {
		t.Fatalf("carried obligation missing from active setup: %+v, %v", loaded, err)
	}

	draft.Obligations = draft.Obligations[1:]
	draft.Obligations[0].ID = loaded.Setup.Obligations[1].ID
	if _, err := service.save(ctx, userID, today, draft); err != nil {
		t.Fatal(err)
	}
	summary, err = service.summary(ctx, userID, today)
	if err != nil || summary == nil || summary.AvailableFunds != 1_750_000 || summary.UnpaidObligations != 50_000 {
		t.Fatalf("removed obligation still counted: %+v, %v", summary, err)
	}
	var remaining int64
	if err := db.Model(&entities.Obligation{}).Where("id = ?::text::uuid", oldItem).Count(&remaining).Error; err != nil || remaining != 0 {
		t.Fatalf("removed obligation still stored: %d, %v", remaining, err)
	}
}

// financeTestDB migrates a temporary schema and drops it after the test.
func financeTestDB(t *testing.T, dsn string) *gorm.DB {
	t.Helper()
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	admin, err := postgres.Open(ctx, dsn)
	if err != nil {
		t.Fatal(err)
	}
	adminPool, err := admin.DB()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = adminPool.Close() })
	// rand.Text returns base32 letters and digits only, so the identifier is safe.
	schema := "rantau_finance_" + strings.ToLower(rand.Text()[:16])
	if err := admin.WithContext(ctx).Exec(`CREATE SCHEMA "` + schema + `"`).Error; err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		cleanup, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		if err := admin.WithContext(cleanup).Exec(`DROP SCHEMA "` + schema + `" CASCADE`).Error; err != nil {
			t.Error(err)
		}
	})
	settings, err := url.Parse(dsn)
	if err != nil {
		t.Fatal(err)
	}
	query := settings.Query()
	query.Set("search_path", schema)
	settings.RawQuery = query.Encode()
	db, err := postgres.Open(ctx, settings.String())
	if err != nil {
		t.Fatal(err)
	}
	pool, err := db.DB()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = pool.Close() })
	if _, err := database.Apply(ctx, db, false); err != nil {
		t.Fatal(err)
	}
	return db
}
