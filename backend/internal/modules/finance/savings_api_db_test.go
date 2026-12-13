package finance

import (
	"bytes"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"reflect"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
	"rantauplus/backend/database/entities"
	domain "rantauplus/backend/internal/domain/finance"
	"rantauplus/backend/internal/modules/auth"
)

// This test exercises real loopback HTTP, persistent bearer sessions and PostgreSQL.
// financeTestDB owns and drops its isolated schema; no existing account is used.
func TestDailySpendingPersonalAPI(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	db := financeTestDB(t, dsn)
	setup := NewSetupService(db)
	owner := createFinanceUser(t, db, "savings-owner@example.test")
	other := createFinanceUser(t, db, "savings-other@example.test")
	empty := createFinanceUser(t, db, "savings-empty@example.test")
	const timezone = "Asia/Jayapura"
	if err := db.Exec("UPDATE users SET timezone = ? WHERE id = ?::text::uuid", timezone, owner).Error; err != nil {
		t.Fatal(err)
	}
	today := userToday(time.Now(), timezone)
	day, err := time.Parse(setupDateLayout, today)
	if err != nil {
		t.Fatal(err)
	}
	start, next := day.AddDate(0, 0, -9).Format(setupDateLayout), day.AddDate(0, 0, 20).Format(setupDateLayout)
	var period string
	if err := db.Raw(`INSERT INTO financial_periods (user_id, start_date, next_income_date, opening_balance, reserve_amount)
		VALUES (?::text::uuid, ?::date, ?::date, 2300000, 150000) RETURNING id::text`, owner, start, next).Row().Scan(&period); err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`INSERT INTO obligations (user_id, setup_period_id, name, amount, due_date)
		VALUES (?::text::uuid, ?::text::uuid, 'Kos sintetis', 250000, ?::date)`, owner, period, next).Error; err != nil {
		t.Fatal(err)
	}
	transactions := NewTransactionService(db)
	categories, err := transactions.categories(t.Context(), owner)
	if err != nil {
		t.Fatal(err)
	}
	ids := map[string]string{}
	for _, item := range categories {
		ids[item.Type+"/"+item.Name] = item.ID
	}
	for _, input := range []transactionInput{
		{Type: "INCOME", Amount: 200_000, CategoryID: ids["INCOME/Beasiswa"], Date: today},
		{Type: "EXPENSE", Amount: 800_000, CategoryID: ids["EXPENSE/Makanan & Minuman"], Date: today},
	} {
		if _, err := transactions.record(t.Context(), owner, today, input); err != nil {
			t.Fatal(err)
		}
	}
	otherToday := userToday(time.Now(), "Asia/Jakarta")
	otherDay, _ := time.Parse(setupDateLayout, otherToday)
	if _, err := setup.save(t.Context(), other, otherToday, setupInput{OpeningBalance: 400_000, NextIncomeDate: otherDay.AddDate(0, 0, 20).Format(setupDateLayout)}); err != nil {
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
	call := func(token, body string, want int) []byte {
		t.Helper()
		req, err := http.NewRequestWithContext(t.Context(), http.MethodPost, server.URL+"/api/v1/finance/simulations/daily-spending", strings.NewReader(body))
		if err != nil {
			t.Fatal(err)
		}
		req.Header.Set("Content-Type", "application/json")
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
			t.Fatalf("unexpected HTTP status=%d want=%d cache=%q", response.StatusCode, want, response.Header.Get("Cache-Control"))
		}
		if want != http.StatusOK {
			var failure struct {
				Error struct{ Code, Message string }
			}
			if json.Unmarshal(raw, &failure) != nil || failure.Error.Code == "" || failure.Error.Message == "" {
				t.Fatal("invalid error envelope")
			}
		}
		return raw
	}
	decode := func(raw []byte) domain.SavingsSimulation {
		t.Helper()
		var result struct{ Data domain.SavingsSimulation }
		if err := json.Unmarshal(raw, &result); err != nil {
			t.Fatal(err)
		}
		return result.Data
	}
	before := savingsDatabaseSnapshot(t, db)
	result := decode(call(ownerToken, `{"daily_spending":65000}`, http.StatusOK))
	if result.AvailableFunds != 1_300_000 || result.RemainingDays != 20 || result.SimulatedRunwayDays != 20 ||
		result.CurrentRunwayDays == nil || *result.CurrentRunwayDays != 16.25 ||
		result.CurrentRunwayGapDays == nil || *result.CurrentRunwayGapDays != -3.75 || !result.EnoughUntilNextIncome {
		t.Fatalf("incorrect owner simulation: %+v", result)
	}
	if again := decode(call(ownerToken, `{"daily_spending":65000}`, http.StatusOK)); !reflect.DeepEqual(result, again) {
		t.Fatal("repeated simulation changed result")
	}
	otherResult := decode(call(otherToken, `{"daily_spending":65000}`, http.StatusOK))
	if otherResult.AvailableFunds != 400_000 || otherResult.EnoughUntilNextIncome || otherResult.CurrentRunwayDays != nil {
		t.Fatalf("another account did not use its own finances: %+v", otherResult)
	}
	if raw := call(emptyToken, `{"daily_spending":65000}`, http.StatusConflict); !bytes.Contains(raw, []byte("SETUP_REQUIRED")) {
		t.Fatal("missing period error mismatch")
	}
	for _, token := range []string{"", "invalid-token", expiredToken} {
		call(token, `{"daily_spending":65000}`, http.StatusUnauthorized)
	}
	for _, body := range []string{
		`{"daily_spending":0}`,
		`{"daily_spending":65000,"user_id":"` + other + `"}`,
		`{"daily_spending":65000,"available_funds":99999999}`,
	} {
		call(ownerToken, body, http.StatusBadRequest)
	}
	if !reflect.DeepEqual(before, savingsDatabaseSnapshot(t, db)) {
		t.Fatal("simulation changed persisted rows")
	}

	if err := db.Exec("UPDATE auth_sessions SET revoked_at = now() WHERE user_id = ?::text::uuid", owner).Error; err != nil {
		t.Fatal(err)
	}
	call(ownerToken, `{"daily_spending":65000}`, http.StatusUnauthorized)
	t.Log("real HTTP/PostgreSQL: owner funds=1300000, current runway=16.25, simulated runway=20, gap=0, enough=true; another account funds=400000; repeated simulation left persisted rows unchanged")
}

func savingsTestSession(t *testing.T, db *gorm.DB, userID string, expired bool) string {
	t.Helper()
	raw := make([]byte, 32)
	if _, err := rand.Read(raw); err != nil {
		t.Fatal(err)
	}
	token := base64.RawURLEncoding.EncodeToString(raw)
	hash := sha256.Sum256([]byte(token))
	now := time.Now()
	accessUntil := now.Add(time.Hour)
	if expired {
		accessUntil = now.Add(-time.Minute)
	}
	session := entities.AuthSession{AccessTokenHash: hex.EncodeToString(hash[:]), AccessExpiresAt: accessUntil, ExpiresAt: now.Add(2 * time.Hour)}
	if err := session.UserID.Scan(userID); err != nil {
		t.Fatal(err)
	}
	if err := db.Create(&session).Error; err != nil {
		t.Fatal(err)
	}
	return token
}

func savingsDatabaseSnapshot(t *testing.T, db *gorm.DB) map[string]string {
	t.Helper()
	result := map[string]string{}
	for _, table := range []string{"users", "auth_sessions", "financial_periods", "transactions", "obligations", "categories", "reminders"} {
		var raw string
		// Table names are fixed test constants; rows include updated_at and all other columns.
		if err := db.Raw("SELECT COALESCE(jsonb_agg(to_jsonb(row) ORDER BY id), '[]'::jsonb)::text FROM " + table + " AS row").Row().Scan(&raw); err != nil {
			t.Fatal(err)
		}
		result[table] = raw
	}
	return result
}
