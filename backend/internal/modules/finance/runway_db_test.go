package finance

import (
	"bytes"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"reflect"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	domain "rantauplus/backend/internal/domain/finance"
	"rantauplus/backend/internal/modules/auth"
)

// TestRunwayPersonalAPI builds the official demo (Rp1.300.000 available,
// 20 days left, runway 16,25 days) through real services and reads it over HTTP.
func TestRunwayPersonalAPI(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	db := financeTestDB(t, dsn)
	setup := NewSetupService(db)
	owner := createFinanceUser(t, db, "runway-owner@example.test")
	other := createFinanceUser(t, db, "runway-other@example.test")
	empty := createFinanceUser(t, db, "runway-empty@example.test")
	const timezone = "Asia/Jakarta"
	if err := db.Exec("UPDATE users SET timezone = ?", timezone).Error; err != nil {
		t.Fatal(err)
	}
	today := userToday(time.Now(), timezone)
	day, err := time.Parse(setupDateLayout, today)
	if err != nil {
		t.Fatal(err)
	}
	date := func(offset int) string { return day.AddDate(0, 0, offset).Format(setupDateLayout) }

	transactions := NewTransactionService(db)
	categories, err := transactions.categories(t.Context(), owner)
	if err != nil {
		t.Fatal(err)
	}
	ids := map[string]string{}
	for _, item := range categories {
		ids[item.Type+"/"+item.Name] = item.ID
	}

	// An expense in an earlier period must not appear in the chart.
	var oldPeriod string
	if err := db.Raw(`INSERT INTO financial_periods (user_id, start_date, next_income_date, opening_balance, reserve_amount)
		VALUES (?::text::uuid, ?::date, ?::date, 1000000, 0) RETURNING id::text`, owner, date(-40), date(-10)).Row().Scan(&oldPeriod); err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`INSERT INTO transactions (user_id, period_id, category_id, category_is_shared, type, amount, transaction_date)
		VALUES (?::text::uuid, ?::text::uuid, ?::text::uuid, true, 'EXPENSE', 999000, ?::date)`,
		owner, oldPeriod, ids["EXPENSE/Makanan & Minuman"], date(-20)).Error; err != nil {
		t.Fatal(err)
	}

	var period string
	if err := db.Raw(`INSERT INTO financial_periods (user_id, start_date, next_income_date, opening_balance, reserve_amount)
		VALUES (?::text::uuid, ?::date, ?::date, 2300000, 150000) RETURNING id::text`, owner, date(-9), date(20)).Row().Scan(&period); err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`INSERT INTO obligations (user_id, setup_period_id, name, amount, due_date)
		VALUES (?::text::uuid, ?::text::uuid, 'Kos sintetis', 250000, ?::date)`, owner, period, date(20)).Error; err != nil {
		t.Fatal(err)
	}
	for _, input := range []transactionInput{
		{Type: "EXPENSE", Amount: 300_000, CategoryID: ids["EXPENSE/Makanan & Minuman"], Date: date(-8)},
		{Type: "EXPENSE", Amount: 200_000, CategoryID: ids["EXPENSE/Makanan & Minuman"], Date: today},
		{Type: "INCOME", Amount: 200_000, CategoryID: ids["INCOME/Beasiswa"], Date: today},
	} {
		if _, err := transactions.record(t.Context(), owner, today, input); err != nil {
			t.Fatal(err)
		}
	}
	// Tandai Lunas records today's Rp300.000 obligation payment.
	obligations := NewObligationService(db)
	bill, err := obligations.create(t.Context(), owner, today, obligationInput{Name: "Pulsa sintetis", Amount: 300_000, DueDate: date(5)})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := obligations.pay(t.Context(), owner, today, bill.Obligation.ID); err != nil {
		t.Fatal(err)
	}

	if _, err := setup.save(t.Context(), other, today, setupInput{OpeningBalance: 400_000, NextIncomeDate: date(20)}); err != nil {
		t.Fatal(err)
	}
	if _, err := transactions.record(t.Context(), other, today,
		transactionInput{Type: "EXPENSE", Amount: 50_000, CategoryID: ids["EXPENSE/Makanan & Minuman"], Date: today}); err != nil {
		t.Fatal(err)
	}

	ownerToken := savingsTestSession(t, db, owner, false)
	otherToken := savingsTestSession(t, db, other, false)
	emptyToken := savingsTestSession(t, db, empty, false)
	expiredToken := savingsTestSession(t, db, owner, true)
	sessions, err := auth.NewService(auth.NewRepository(db), bytes.Repeat([]byte{1}, 32), "")
	if err != nil {
		t.Fatal(err)
	}
	router := gin.New()
	RegisterSetupRoutes(router.Group("/api/v1"), sessions, setup)
	server := httptest.NewServer(router)
	t.Cleanup(server.Close)
	client := server.Client()
	client.Timeout = 10 * time.Second
	call := func(token string, want int) []byte {
		t.Helper()
		req, err := http.NewRequestWithContext(t.Context(), http.MethodGet, server.URL+"/api/v1/finance/runway", nil)
		if err != nil {
			t.Fatal(err)
		}
		if token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}
		response, err := client.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		defer response.Body.Close()
		raw, err := io.ReadAll(response.Body)
		if err != nil {
			t.Fatal(err)
		}
		if response.StatusCode != want || response.Header.Get("Cache-Control") != "no-store" {
			t.Fatalf("unexpected HTTP status=%d want=%d cache=%q body=%s", response.StatusCode, want, response.Header.Get("Cache-Control"), raw)
		}
		return raw
	}
	decode := func(raw []byte) domain.Runway {
		t.Helper()
		var result struct{ Data domain.Runway }
		if err := json.Unmarshal(raw, &result); err != nil {
			t.Fatal(err)
		}
		return result.Data
	}

	before := savingsDatabaseSnapshot(t, db)
	result := decode(call(ownerToken, http.StatusOK))
	summary := result.Summary
	if summary.AvailableFunds != 1_300_000 || summary.Period.RemainingDays != 20 || summary.Expenses != 800_000 ||
		summary.RunwayDays == nil || *summary.RunwayDays != 16.25 || summary.RiskStatus != "WASPADA" {
		t.Fatalf("ringkasan demo tidak sesuai: %+v", summary)
	}
	if result.RunwayGapDays == nil || *result.RunwayGapDays != -3.75 {
		t.Fatalf("selisih runway harus -3,75 hari: %v", result.RunwayGapDays)
	}
	if len(result.DailySpending) != 10 {
		t.Fatalf("harus ada 10 hari berjalan, dapat %d", len(result.DailySpending))
	}
	for index, got := range result.DailySpending {
		want := domain.DaySpending{Date: date(index - 9)}
		switch want.Date {
		case date(-8):
			want.Amount = 300_000
		case today:
			want.Amount, want.ObligationAmount = 500_000, 300_000
		}
		if got != want {
			t.Fatalf("hari ke-%d: dapat %+v, harus %+v", index+1, got, want)
		}
	}
	if again := decode(call(ownerToken, http.StatusOK)); !reflect.DeepEqual(result, again) {
		t.Fatal("permintaan berulang mengubah hasil")
	}

	otherResult := decode(call(otherToken, http.StatusOK))
	if !reflect.DeepEqual(otherResult.DailySpending, []domain.DaySpending{{Date: today, Amount: 50_000}}) ||
		otherResult.Summary.AvailableFunds != 350_000 {
		t.Fatalf("akun lain harus memakai datanya sendiri: %+v", otherResult)
	}
	if raw := call(emptyToken, http.StatusConflict); !bytes.Contains(raw, []byte(`"SETUP_REQUIRED"`)) {
		t.Fatalf("tanpa periode aktif harus SETUP_REQUIRED: %s", raw)
	}
	for _, token := range []string{"", "invalid-token", expiredToken} {
		call(token, http.StatusUnauthorized)
	}
	if !reflect.DeepEqual(before, savingsDatabaseSnapshot(t, db)) {
		t.Fatal("membaca runway mengubah data")
	}
}
