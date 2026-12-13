package finance

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	domain "rantauplus/backend/internal/domain/finance"
	"rantauplus/backend/internal/modules/auth"
)

func TestDailySpendingCalendarBoundaries(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	db := financeTestDB(t, dsn)
	owner := createFinanceUser(t, db, "calendar-owner@example.test")
	setup := NewSetupService(db)
	if _, err := setup.save(t.Context(), owner, "2026-12-01", setupInput{OpeningBalance: 200_000, NextIncomeDate: "2026-12-03"}); err != nil {
		t.Fatal(err)
	}
	transactions := NewTransactionService(db)
	categories, err := transactions.categories(t.Context(), owner)
	if err != nil {
		t.Fatal(err)
	}
	var categoryID string
	for _, item := range categories {
		if item.Type == "EXPENSE" && item.Name == "Makanan & Minuman" {
			categoryID = item.ID
		}
	}
	if _, err := transactions.record(t.Context(), owner, "2026-12-01", transactionInput{Type: "EXPENSE", Amount: 20_000, CategoryID: categoryID}); err != nil {
		t.Fatal(err)
	}
	token := savingsTestSession(t, db, owner, false)
	sessions, err := auth.NewService(auth.NewRepository(db), make([]byte, 32), "")
	if err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		name, instant, timezone, today string
		remaining, elapsed             int64
		current                        float64
		status                         int
	}{
		{"Jakarta before midnight", "2026-12-01T16:59:59Z", "Asia/Jakarta", "2026-12-01", 2, 1, 9, 200},
		{"Jakarta exact midnight", "2026-12-01T17:00:00Z", "Asia/Jakarta", "2026-12-02", 1, 2, 18, 200},
		{"UTC same instant previous day", "2026-12-01T17:00:00Z", "UTC", "2026-12-01", 2, 1, 9, 200},
		{"Makassar exact midnight", "2026-12-01T16:00:00Z", "Asia/Makassar", "2026-12-02", 1, 2, 18, 200},
		{"Jayapura before midnight", "2026-12-01T14:59:59Z", "Asia/Jayapura", "2026-12-01", 2, 1, 9, 200},
		{"Jayapura exact midnight", "2026-12-01T15:00:00Z", "Asia/Jayapura", "2026-12-02", 1, 2, 18, 200},
		{"income date starts", "2026-12-02T17:00:00Z", "Asia/Jakarta", "2026-12-03", 0, 0, 0, 409},
		{"before period starts", "2026-11-30T16:59:59Z", "Asia/Jakarta", "2026-11-30", 0, 0, 0, 409},
	} {
		t.Run(tc.name, func(t *testing.T) {
			instant, err := time.Parse(time.RFC3339, tc.instant)
			if err != nil {
				t.Fatal(err)
			}
			if err := db.Exec("UPDATE users SET timezone = ? WHERE id = ?::text::uuid", tc.timezone, owner).Error; err != nil {
				t.Fatal(err)
			}
			reader := NewSetupService(db)
			clockCalls := 0
			reader.now = func() time.Time {
				clockCalls++
				return instant
			}
			router := gin.New()
			RegisterSetupRoutes(router.Group("/api/v1"), sessions, reader)
			req := httptest.NewRequestWithContext(t.Context(), http.MethodPost, "/api/v1/finance/simulations/daily-spending", strings.NewReader(`{"daily_spending":90000}`))
			req.Header.Set("Authorization", "Bearer "+token)
			req.Header.Set("Content-Type", "application/json")
			rec := httptest.NewRecorder()
			router.ServeHTTP(rec, req)
			if clockCalls != 1 {
				t.Fatalf("request must read the clock exactly once, got %d", clockCalls)
			}
			if rec.Code != tc.status || rec.Header().Get("Cache-Control") != "no-store" {
				t.Fatalf("wrong calendar response: HTTP %d expected %d", rec.Code, tc.status)
			}
			summary, err := reader.SummaryForAccount(t.Context(), owner, tc.timezone)
			if err != nil {
				t.Fatal(err)
			}
			if tc.status == 409 {
				if summary != nil || !strings.Contains(rec.Body.String(), "SETUP_REQUIRED") {
					t.Fatal("outside active period must require setup")
				}
				return
			}
			if summary == nil || summary.Period.AsOfDate != tc.today || summary.Period.RemainingDays != tc.remaining || summary.Period.ElapsedDays != tc.elapsed {
				t.Fatalf("wrong period for fixed instant: %+v", summary)
			}
			var reply struct{ Data domain.SavingsSimulation }
			if err := json.Unmarshal(rec.Body.Bytes(), &reply); err != nil {
				t.Fatal(err)
			}
			if reply.Data.AvailableFunds != 180_000 || reply.Data.RemainingDays != tc.remaining ||
				reply.Data.CurrentRunwayDays == nil || *reply.Data.CurrentRunwayDays != tc.current ||
				reply.Data.CurrentRunwayGapDays == nil || *reply.Data.CurrentRunwayGapDays != tc.current-float64(tc.remaining) ||
				reply.Data.SimulatedRunwayDays != 2 || reply.Data.SimulatedRunwayGapDays != 2-float64(tc.remaining) || !reply.Data.EnoughUntilNextIncome {
				t.Fatalf("incorrect midnight simulation: %+v", reply.Data)
			}
		})
	}
}

func TestUserTodayFallsBackToJakarta(t *testing.T) {
	instant := time.Date(2026, 12, 1, 17, 0, 0, 0, time.UTC)
	for _, timezone := range []string{"", "not/a-zone"} {
		if got := userToday(instant, timezone); got != "2026-12-02" {
			t.Fatalf("timezone %q mapped to %s", timezone, got)
		}
	}
}
