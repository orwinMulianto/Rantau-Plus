package finance

import (
	"context"
	"errors"
	"net/url"
	"os"
	"testing"
	"time"

	"gorm.io/gorm"
	"rantauplus/backend/database/postgres"
)

func TestSummaryKeepsSnapshotAcrossSetupChange(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	db := financeTestDB(t, dsn)
	owner := createFinanceUser(t, db, "snapshot-owner@example.test")
	service := NewSetupService(db)
	const today = "2026-12-02"
	old := setupInput{OpeningBalance: 1_000_000, NextIncomeDate: "2026-12-22", ReserveAmount: 100_000,
		Obligations: []setupObligation{{Name: "Kos lama", Amount: 100_000}}}
	before, err := service.save(ctx, owner, today, old)
	if err != nil {
		t.Fatal(err)
	}
	if before.AvailableFunds != 800_000 {
		t.Fatal("incorrect pre-change control")
	}

	// Independent pool ensures the setup commit can happen while the read transaction is open.
	var schema string
	if err := db.Raw("SELECT current_schema()").Row().Scan(&schema); err != nil {
		t.Fatal(err)
	}
	settings, err := url.Parse(dsn)
	if err != nil {
		t.Fatal(err)
	}
	query := settings.Query()
	query.Set("search_path", schema)
	settings.RawQuery = query.Encode()
	writerDB, err := postgres.Open(ctx, settings.String())
	if err != nil {
		t.Fatal(err)
	}
	writerPool, err := writerDB.DB()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = writerPool.Close() })
	writer := NewSetupService(writerDB)
	updated := old
	updated.ReserveAmount = 200_000
	updated.Obligations = []setupObligation{{Name: "Kos baru", Amount: 200_000}}
	fired := false
	const hook = "test:savings-setup-between-reads"
	if err := db.Callback().Query().After("gorm:query").Register(hook, func(tx *gorm.DB) {
		if fired || tx.Error != nil || tx.Statement.Table != "financial_periods" {
			return
		}
		fired = true
		// Deterministic barrier: commit the real writer after period SELECT, before totals SELECT.
		written, err := writer.save(ctx, owner, today, updated)
		if err != nil {
			tx.AddError(err)
			return
		}
		if written.AvailableFunds != 600_000 {
			tx.AddError(gorm.ErrInvalidData)
		}
	}); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = db.Callback().Query().Remove(hook) })
	result, err := service.summary(ctx, owner, today)
	if err != nil {
		t.Fatal(err)
	}
	if !fired {
		t.Fatal("writer barrier did not execute")
	}
	if result == nil || result.AvailableFunds != before.AvailableFunds || result.Reserve != before.Reserve || result.UnpaidObligations != before.UnpaidObligations {
		t.Fatalf("mixed snapshot after committed setup change: got=%+v; expected old funds=%d reserve=%d unpaid=%d", result, before.AvailableFunds, before.Reserve, before.UnpaidObligations)
	}
	fresh, err := service.summary(ctx, owner, today)
	if err != nil || fresh == nil || fresh.AvailableFunds != 600_000 || fresh.Reserve != 200_000 || fresh.UnpaidObligations != 200_000 {
		t.Fatalf("new request must observe committed setup: %+v err=%v", fresh, err)
	}
	cancelled, stop := context.WithCancel(ctx)
	stop()
	if result, err := service.summary(cancelled, owner, today); result != nil || !errors.Is(err, context.Canceled) {
		t.Fatalf("cancelled read must return no data and context cancellation, got %+v err=%v", result, err)
	}
	if _, err := service.summary(ctx, owner, today); err != nil {
		t.Fatalf("read after cancellation failed: %v", err)
	}
	t.Log("barrier verified: in-flight summary remains 800000; next request sees committed 600000, never mixed 700000")
}
