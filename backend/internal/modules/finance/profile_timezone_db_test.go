package finance

import (
	"encoding/json"
	"io"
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

func TestProfileTimezoneFinancialHTTPPostgres(t *testing.T) {
	dsn := os.Getenv("PROFILE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set PROFILE_TEST_DATABASE_URL to a disposable PostgreSQL database")
	}
	db := financeTestDB(t, dsn)
	owner := createFinanceUser(t, db, "profile-calendar@example.test")
	setup := NewSetupService(db)
	if _, err := setup.save(t.Context(), owner, "2026-12-01", setupInput{OpeningBalance: 200000, NextIncomeDate: "2026-12-03"}); err != nil {
		t.Fatal(err)
	}
	transactions := NewTransactionService(db)
	categories, err := transactions.categories(t.Context(), owner)
	if err != nil {
		t.Fatal(err)
	}
	var category string
	for _, c := range categories {
		if c.Type == "EXPENSE" && c.Name == "Makanan & Minuman" {
			category = c.ID
		}
	}
	if category == "" {
		t.Fatal("required category fixture missing")
	}
	if _, err := transactions.record(t.Context(), owner, "2026-12-01", transactionInput{Type: "EXPENSE", Amount: 20000, CategoryID: category}); err != nil {
		t.Fatal(err)
	}
	token := savingsTestSession(t, db, owner, false)
	sessions, err := auth.NewService(auth.NewRepository(db), make([]byte, 32), "")
	if err != nil {
		t.Fatal(err)
	}
	// Same instant: Dec1 23:30 Jakarta, Dec2 00:30 Makassar, Dec2 01:30 Jayapura.
	setup.now = func() time.Time { return time.Date(2026, 12, 1, 16, 30, 0, 0, time.UTC) }
	router := gin.New()
	auth.RegisterRoutes(router.Group("/api/v1"), sessions)
	RegisterSetupRoutes(router.Group("/api/v1"), sessions, setup)
	server := httptest.NewServer(router)
	t.Cleanup(server.Close)
	client := server.Client()
	client.Timeout = 10 * time.Second
	call := func(method, path, body string) []byte {
		t.Helper()
		req, err := http.NewRequestWithContext(t.Context(), method, server.URL+path, strings.NewReader(body))
		if err != nil {
			t.Fatal(err)
		}
		req.Header.Set("Authorization", "Bearer "+token)
		req.Header.Set("Content-Type", "application/json")
		resp, err := client.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		defer resp.Body.Close()
		raw, err := io.ReadAll(resp.Body)
		if err != nil {
			t.Fatal(err)
		}
		if resp.StatusCode != 200 || resp.Header.Get("Cache-Control") != "no-store" {
			t.Fatalf("HTTP %d: %s", resp.StatusCode, raw)
		}
		return raw
	}
	var before string
	query := `SELECT jsonb_build_object('periods',(SELECT jsonb_agg(to_jsonb(p)) FROM financial_periods p),'transactions',(SELECT jsonb_agg(to_jsonb(x)) FROM transactions x))::text`
	if err := db.Raw(query).Row().Scan(&before); err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		zone, today      string
		remaining, spent int64
	}{
		{"Asia/Jakarta", "2026-12-01", 2, 20000},
		{"Asia/Makassar", "2026-12-02", 1, 0},
		{"Asia/Jayapura", "2026-12-02", 1, 0},
		{"UTC", "2026-12-01", 2, 20000},
	} {
		call("PATCH", "/api/v1/auth/profile", `{"timezone":"`+tc.zone+`"}`)
		var out struct{ Data domain.Summary }
		if err := json.Unmarshal(call("GET", "/api/v1/finance/summary", ""), &out); err != nil {
			t.Fatal(err)
		}
		if out.Data.Period.AsOfDate != tc.today || out.Data.Period.RemainingDays != tc.remaining || out.Data.SpentToday != tc.spent || out.Data.AvailableFunds != 180000 || out.Data.Expenses != 20000 {
			t.Fatalf("timezone %s wrong finance response: %+v", tc.zone, out.Data)
		}
	}
	var after string
	if err := db.Raw(query).Row().Scan(&after); err != nil || after != before {
		t.Fatal("profile timezone rewrote historical financial dates/rows")
	}
	t.Log("actual profile PATCH changes next authenticated finance summary at fixed midnight boundary; Jakarta/Makassar/Jayapura/UTC; stored history unchanged")
}
