package auth

import (
	"bytes"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"reflect"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
)

func TestProfilePersonalHTTPPostgres(t *testing.T) {
	dsn := os.Getenv("PROFILE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set PROFILE_TEST_DATABASE_URL to a disposable PostgreSQL database")
	}
	db := testPool(t, dsn)
	svc, err := NewService(NewRepository(db), bytes.Repeat([]byte{1}, 32), "")
	if err != nil {
		t.Fatal(err)
	}
	makeUser := func(email string) (string, Tokens) {
		t.Helper()
		var id string
		err := db.Raw(`INSERT INTO users(name,email,password_hash,email_verified_at,timezone)
			VALUES ('Synthetic',?,'unused',now(),'Asia/Jakarta') RETURNING id::text`, email).Row().Scan(&id)
		if err != nil {
			t.Fatal(err)
		}
		tokens, err := issueTokens()
		if err != nil {
			t.Fatal(err)
		}
		if err := svc.repo.createSession(t.Context(), credentials{id: id, email: email, passwordHash: "unused"}, tokens); err != nil {
			t.Fatal(err)
		}
		return id, tokens
	}
	owner, a := makeUser("profile-a@example.test")
	other, b := makeUser("profile-b@example.test")
	a2, err := issueTokens()
	if err != nil {
		t.Fatal(err)
	}
	if err := svc.repo.createSession(t.Context(), credentials{id: owner, email: "profile-a@example.test", passwordHash: "unused"}, a2); err != nil {
		t.Fatal(err)
	}
	router := gin.New()
	RegisterRoutes(router.Group("/api/v1"), svc)
	server := httptest.NewServer(router)
	t.Cleanup(server.Close)
	client := server.Client()
	client.Timeout = 10 * time.Second
	type reply struct {
		status int
		raw    []byte
		header http.Header
		err    error
	}
	call := func(method, token, body string) reply {
		path := "/api/v1/auth/profile"
		if method == "GET" {
			path = "/api/v1/auth/me"
		}
		req, err := http.NewRequestWithContext(t.Context(), method, server.URL+path, strings.NewReader(body))
		if err != nil {
			return reply{err: err}
		}
		req.Header.Set("Content-Type", "application/json")
		if token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}
		resp, err := client.Do(req)
		if err != nil {
			return reply{err: err}
		}
		defer resp.Body.Close()
		raw, err := io.ReadAll(resp.Body)
		return reply{resp.StatusCode, raw, resp.Header, err}
	}
	want := func(r reply, status int) Account {
		t.Helper()
		if r.err != nil {
			t.Fatal(r.err)
		}
		if r.status != status || r.header.Get("Cache-Control") != "no-store" {
			t.Fatalf("HTTP %d want %d, body=%s", r.status, status, r.raw)
		}
		for _, secret := range []string{a.AccessToken, a.RefreshToken, a2.AccessToken, b.AccessToken, "password_hash", "access_token_hash", "SQLSTATE"} {
			if bytes.Contains(r.raw, []byte(secret)) {
				t.Fatal("sensitive profile response")
			}
		}
		var envelope struct {
			Data  Account
			Error struct{ Code, Message string }
		}
		if json.Unmarshal(r.raw, &envelope) != nil {
			t.Fatal("invalid response JSON")
		}
		if status >= 400 && (envelope.Error.Code == "" || envelope.Error.Message == "") {
			t.Fatal("missing error envelope")
		}
		return envelope.Data
	}
	original := want(call("GET", a.AccessToken, ""), 200)
	if original.City != "" || original.ID != owner {
		t.Fatal("legacy city must be empty")
	}
	foreign := want(call("GET", b.AccessToken, ""), 200)
	// Populate financial fixtures: an empty-table snapshot would miss row updates.
	var period string
	if err := db.Raw(`INSERT INTO financial_periods(user_id,start_date,next_income_date,opening_balance,reserve_amount)
		VALUES (?::uuid,'2026-12-01','2026-12-31',1000000,100000) RETURNING id::text`, owner).Row().Scan(&period); err != nil {
		t.Fatal(err)
	}
	seed := db.Exec(`INSERT INTO transactions(user_id,period_id,category_id,type,amount,transaction_date)
		SELECT ?::uuid,?::uuid,id,'EXPENSE',25000,'2026-12-02' FROM categories
		WHERE user_id IS NULL AND type='EXPENSE' AND name='Makanan & Minuman'`, owner, period)
	if seed.Error != nil || seed.RowsAffected != 1 {
		t.Fatal("transaction fixture category missing or invalid")
	}
	if err := db.Exec(`INSERT INTO obligations(user_id,setup_period_id,name,amount,due_date)
		VALUES (?::uuid,?::uuid,'Synthetic bill',100000,'2026-12-15')`, owner, period).Error; err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`INSERT INTO reminders(user_id,title,due_at) VALUES (?::uuid,'Synthetic reminder','2026-12-15T09:00:00Z')`, owner).Error; err != nil {
		t.Fatal(err)
	}
	protected := profileProtectedRows(t, db)
	// Invalid input must not persist any changes, including limiter attempts.
	var before string
	snapshot := func() string {
		var value string
		if err := db.Raw(`SELECT COALESCE(jsonb_agg(to_jsonb(t) ORDER BY to_jsonb(t)::text),'[]'::jsonb)::text FROM auth_rate_limits t`).Row().Scan(&value); err != nil {
			t.Fatal(err)
		}
		return value
	}
	before = snapshot()
	for _, body := range []string{`{}`, `{"email":"stolen@example.test"}`, `{"name":"bad","user_id":"` + other + `"}`, `{"timezone":"Local"}`, `{"city":null}`} {
		want(call("PATCH", a.AccessToken, body), 400)
	}
	want(call("PATCH", "", `{"name":"X"}`), 401)
	want(call("PATCH", "bad-token", `{"name":"X"}`), 401)
	if snapshot() != before {
		t.Fatal("invalid input consumed update quota")
	}
	if got := want(call("GET", a.AccessToken, ""), 200); !reflect.DeepEqual(got, original) {
		t.Fatal("invalid input changed profile")
	}
	updated := want(call("PATCH", a.AccessToken, `{"name":"  Tony  ","city":" Surabaya ","timezone":"Asia/Makassar"}`), 200)
	if updated.Name != "Tony" || updated.City != "Surabaya" || updated.Timezone != "Asia/Makassar" || updated.Email != original.Email {
		t.Fatal("profile not normalized/persisted")
	}
	if got := want(call("GET", a2.AccessToken, ""), 200); !reflect.DeepEqual(got, updated) {
		t.Fatal("other session retained stale profile")
	}
	// Atomic partial UPDATE must preserve the other concurrently supplied field.
	var wg sync.WaitGroup
	replies := make(chan reply, 2)
	for _, body := range []string{`{"name":"Concurrent"}`, `{"city":"Malang"}`} {
		wg.Add(1)
		go func(body string) { defer wg.Done(); replies <- call("PATCH", a.AccessToken, body) }(body)
	}
	wg.Wait()
	close(replies)
	for r := range replies {
		want(r, 200)
	}
	got := want(call("GET", a.AccessToken, ""), 200)
	if got.Name != "Concurrent" || got.City != "Malang" || got.Timezone != "Asia/Makassar" {
		t.Fatal("disjoint patches lost changes")
	}
	// Three accepted updates above, seven remaining across the two sessions.
	for i := 0; i < 7; i++ {
		want(call("PATCH", a2.AccessToken, `{"name":"Concurrent"}`), 200)
	}
	want(call("PATCH", a.AccessToken, `{"name":"Limited"}`), 429)
	want(call("PATCH", b.AccessToken, `{"city":"Jayapura"}`), 200)
	foreignAfter := want(call("GET", b.AccessToken, ""), 200)
	if foreignAfter.ID != other || foreignAfter.City != "Jayapura" || foreignAfter.Name != foreign.Name || foreignAfter.Timezone != foreign.Timezone {
		t.Fatal("cross-account mutation")
	}
	if !reflect.DeepEqual(protected, profileProtectedRows(t, db)) {
		t.Fatal("profile writes changed session/financial rows")
	}
	if err := db.Exec(`UPDATE auth_sessions SET revoked_at=now() WHERE access_token_hash=?`, digest(a.AccessToken)).Error; err != nil {
		t.Fatal(err)
	}
	want(call("PATCH", a.AccessToken, `{"city":"Revoked"}`), 401)
	if err := db.Exec(`UPDATE auth_sessions SET access_expires_at=now()-interval '1 minute' WHERE access_token_hash=?`, digest(a2.AccessToken)).Error; err != nil {
		t.Fatal(err)
	}
	want(call("PATCH", a2.AccessToken, `{"city":"Expired"}`), 401)
	t.Log("real HTTP+PostgreSQL sessions: partial profile persistence, invalid no-write/no-quota, cross-account isolation, shared limiter, disjoint concurrency and protected rows unchanged")
}

func profileProtectedRows(t *testing.T, db *gorm.DB) map[string]string {
	t.Helper()
	result := map[string]string{}
	for _, table := range []string{"users", "auth_sessions", "refresh_tokens", "financial_periods", "transactions", "obligations", "categories", "reminders"} {
		var raw string
		expression := "to_jsonb(t)"
		if table == "users" {
			expression = "to_jsonb(t)-'name'-'city'-'timezone'-'updated_at'"
		}
		if err := db.Raw(`SELECT COALESCE(jsonb_agg(` + expression + ` ORDER BY id),'[]'::jsonb)::text FROM ` + table + ` t`).Row().Scan(&raw); err != nil {
			t.Fatal(err)
		}
		result[table] = raw
	}
	return result
}
