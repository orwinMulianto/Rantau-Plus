package httpserver

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"reflect"
	"sort"
	"strings"
	"sync"
	"testing"
	"time"

	"gorm.io/gorm"
	"rantauplus/backend/database"
	"rantauplus/backend/database/entities"
	"rantauplus/backend/database/postgres"
	"rantauplus/backend/internal/modules/assistant"
	"rantauplus/backend/internal/modules/auth"
	"rantauplus/backend/internal/modules/reminder"
)

type reminderHTTPItem struct {
	ID          string     `json:"id"`
	Title       string     `json:"title"`
	Category    string     `json:"category"`
	DueAt       time.Time  `json:"due_at"`
	LeadMinutes int        `json:"lead_minutes"`
	Status      string     `json:"status"`
	CompletedAt *time.Time `json:"completed_at"`
	UpdatedAt   time.Time  `json:"updated_at"`
}

type reminderHTTPReply struct {
	status int
	body   []byte
	header http.Header
	err    error
}

func TestReminderPersonalHTTPPostgres(t *testing.T) {
	dsn := os.Getenv("REMINDER_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set REMINDER_TEST_DATABASE_URL to a disposable PostgreSQL database")
	}
	db := reminderHTTPDatabase(t, dsn)
	now := time.Now().UTC().Truncate(time.Microsecond)
	makeUser := func(email, zone string) string {
		t.Helper()
		u := entities.User{Name: "Reminder synthetic", Email: email, PasswordHash: "unused", EmailVerifiedAt: &now, Timezone: zone}
		if err := db.Create(&u).Error; err != nil {
			t.Fatal(err)
		}
		return u.ID.String()
	}
	owner, other := makeUser("reminder-a@example.test", "Asia/Makassar"), makeUser("reminder-b@example.test", "Asia/Jayapura")
	a, a2 := reminderHTTPSession(t, db, owner, false), reminderHTTPSession(t, db, owner, false)
	b := reminderHTTPSession(t, db, other, false)
	expired, revoked := reminderHTTPSession(t, db, owner, true), reminderHTTPSession(t, db, owner, false)
	hash := sha256.Sum256([]byte(revoked))
	if err := db.Exec(`UPDATE auth_sessions SET revoked_at=now() WHERE access_token_hash=?`, hex.EncodeToString(hash[:])).Error; err != nil {
		t.Fatal(err)
	}
	sessions, err := auth.NewService(auth.NewRepository(db), bytes.Repeat([]byte{1}, 32), "")
	if err != nil {
		t.Fatal(err)
	}
	router := New(false, nil, nil, sessions, nil, assistant.ChatLimit{})
	RegisterReminders(router, sessions, reminder.NewService(db))
	server := httptest.NewServer(router)
	t.Cleanup(server.Close)
	client := server.Client()
	client.Timeout = 10 * time.Second
	call := func(method, path, token, key, body string) reminderHTTPReply {
		req, err := http.NewRequestWithContext(t.Context(), method, server.URL+"/api/v1/reminders"+path, strings.NewReader(body))
		if err != nil {
			return reminderHTTPReply{err: err}
		}
		if token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}
		if key != "" {
			req.Header.Set("Idempotency-Key", key)
		}
		if body != "" {
			req.Header.Set("Content-Type", "application/json; charset=utf-8")
		}
		resp, err := client.Do(req)
		if err != nil {
			return reminderHTTPReply{err: err}
		}
		defer resp.Body.Close()
		raw, err := io.ReadAll(resp.Body)
		return reminderHTTPReply{status: resp.StatusCode, body: raw, header: resp.Header, err: err}
	}
	want := func(r reminderHTTPReply, status int) reminderHTTPReply {
		t.Helper()
		if r.err != nil {
			t.Fatal(r.err)
		}
		if r.status != status || r.header.Get("Cache-Control") != "no-store" {
			t.Fatalf("status=%d want=%d cache=%q body=%s", r.status, status, r.header.Get("Cache-Control"), r.body)
		}
		if status == 401 && r.header.Get("WWW-Authenticate") != "Bearer" {
			t.Fatal("missing bearer challenge")
		}
		for _, private := range []string{a, a2, b, expired, revoked, "password_hash", "request_key", "deleted_at", "SQLSTATE"} {
			if bytes.Contains(r.body, []byte(private)) {
				t.Fatal("private field or raw error reflected")
			}
		}
		if status >= 400 {
			var e struct {
				Error struct{ Code, Message string }
			}
			if json.Unmarshal(r.body, &e) != nil || e.Error.Code == "" || e.Error.Message == "" {
				t.Fatalf("bad error envelope: %s", r.body)
			}
		}
		return r
	}
	item := func(r reminderHTTPReply) reminderHTTPItem {
		t.Helper()
		var out struct {
			Data struct{ Reminder reminderHTTPItem }
		}
		if err := json.Unmarshal(r.body, &out); err != nil {
			t.Fatal(err)
		}
		if out.Data.Reminder.ID == "" {
			t.Fatalf("missing reminder: %s", r.body)
		}
		return out.Data.Reminder
	}
	newBody := func(title string) string {
		raw, err := json.Marshal(map[string]any{"title": title, "category": "STUDY", "due_at": now.Add(48 * time.Hour).Format(time.RFC3339Nano), "lead_minutes": 15})
		if err != nil {
			t.Fatal(err)
		}
		return string(raw)
	}
	before := reminderFinancialSnapshot(t, db)
	for _, token := range []string{"", "bad-token", expired, revoked} {
		want(call("GET", "", token, "", ""), 401)
	}
	key := reminderUUID(t)
	body := newBody("  Belajar integrasi  ")
	created := item(want(call("POST", "", a, key, body), 201))
	if created.Title != "Belajar integrasi" || created.Category != "STUDY" || created.LeadMinutes != 15 || created.Status != "PENDING" || created.CompletedAt != nil || !created.DueAt.Equal(now.Add(48*time.Hour)) {
		t.Fatalf("lost create metadata: %+v", created)
	}
	if !bytes.Contains(want(call("POST", "", a2, key, body), 200).body, []byte(created.ID)) {
		t.Fatal("replay returned different resource")
	}
	want(call("POST", "", a, key, newBody("Different")), 409)
	for _, method := range []string{"POST", "DELETE"} {
		path := "/" + created.ID
		if method == "POST" {
			path += "/complete"
		}
		want(call(method, path, b, "", ""), 404)
	}
	want(call("GET", "?status=INVALID", a, "", ""), 400)
	for _, bad := range []string{`{}`, `null`, `[]`, `{"title":"x","title":"y","category":"STUDY","due_at":"2030-01-01T00:00:00Z","lead_minutes":0}`, newBody("x") + " {}", strings.Replace(newBody("x"), `"lead_minutes":15`, `"lead_minutes":1`, 1), strings.TrimSuffix(newBody("x"), "}") + `,"user_id":"` + other + `"}`} {
		want(call("POST", "", a, reminderUUID(t), bad), 400)
	}
	want(call("POST", "", a, "", newBody("x")), 400)
	var rows int64
	if err := db.Raw(`SELECT count(*) FROM reminders WHERE user_id=?::uuid`, owner).Scan(&rows).Error; err != nil || rows != 1 {
		t.Fatalf("invalid/replay writes: rows=%d err=%v", rows, err)
	}

	// Same UUID is independent across account scope.
	otherItem := item(want(call("POST", "", b, key, newBody("Other account")), 201))
	if otherItem.ID == created.ID {
		t.Fatal("account dedup keys collide")
	}
	concurrentKey := reminderUUID(t)
	concurrentBody := newBody("Concurrent")
	var wg sync.WaitGroup
	replies := make(chan reminderHTTPReply, 8)
	for i := 0; i < 8; i++ {
		wg.Add(1)
		go func(i int) {
			defer wg.Done()
			token := a
			if i%2 == 1 {
				token = a2
			}
			replies <- call("POST", "", token, concurrentKey, concurrentBody)
		}(i)
	}
	wg.Wait()
	close(replies)
	ids := map[string]bool{}
	firsts := 0
	for r := range replies {
		if r.status == 201 {
			firsts++
		} else if r.status != 200 {
			want(r, 200)
		}
		r = want(r, r.status)
		ids[item(r).ID] = true
	}
	if len(ids) != 1 || firsts != 1 {
		t.Fatalf("concurrent create dedup failed: ids=%v firsts=%d", ids, firsts)
	}
	var concurrentID string
	for id := range ids {
		concurrentID = id
	}
	if err := db.Raw(`SELECT count(*) FROM reminders WHERE user_id=?::uuid AND request_key=?::uuid`, owner, concurrentKey).Scan(&rows).Error; err != nil || rows != 1 {
		t.Fatal("duplicate reminder persisted")
	}

	completeReplies := make(chan reminderHTTPReply, 6)
	for i := 0; i < 6; i++ {
		wg.Add(1)
		go func() { defer wg.Done(); completeReplies <- call("POST", "/"+concurrentID+"/complete", a, "", "") }()
	}
	wg.Wait()
	close(completeReplies)
	var completed *reminderHTTPItem
	for r := range completeReplies {
		got := item(want(r, 200))
		if got.Status != "COMPLETED" || got.CompletedAt == nil {
			t.Fatal("missing completion timestamp")
		}
		if completed == nil {
			completed = &got
		} else if !got.CompletedAt.Equal(*completed.CompletedAt) || !got.UpdatedAt.Equal(completed.UpdatedAt) {
			t.Fatal("completion changed on concurrent replay")
		}
	}
	for i := 0; i < 5; i++ {
		item(want(call("POST", "", a, reminderUUID(t), newBody(fmt.Sprintf("Page%d", i))), 201))
	}
	var allIDs []string
	cursor := ""
	seen := map[string]bool{}
	var firstCursor string
	for page := 0; page < 10; page++ {
		path := "?limit=2"
		if cursor != "" {
			path += "&cursor=" + url.QueryEscape(cursor)
		}
		r := want(call("GET", path, a, "", ""), 200)
		var list struct {
			Data struct {
				Items []reminderHTTPItem
				Next  *string `json:"next_cursor"`
			}
		}
		if json.Unmarshal(r.body, &list) != nil || list.Data.Items == nil || len(list.Data.Items) > 2 {
			t.Fatalf("bad page: %s", r.body)
		}
		for _, got := range list.Data.Items {
			if seen[got.ID] || got.ID == otherItem.ID {
				t.Fatal("duplicate/foreign reminder in list")
			}
			seen[got.ID] = true
			allIDs = append(allIDs, got.ID)
		}
		if list.Data.Next == nil {
			break
		}
		cursor = *list.Data.Next
		if cursor == "" {
			t.Fatal("empty nonnull cursor")
		}
		if firstCursor == "" {
			firstCursor = cursor
		}
		if page == 9 {
			t.Fatal("pagination did not terminate")
		}
	}
	if len(allIDs) != 7 || !sort.StringsAreSorted(allIDs) {
		t.Fatalf("keyset page lost data/order: %v", allIDs)
	}
	want(call("GET", "?limit=2&status=COMPLETED&cursor="+url.QueryEscape(firstCursor), a, "", ""), 400)
	want(call("GET", "?limit=2&cursor="+url.QueryEscape(firstCursor), b, "", ""), 400)
	var filtered struct {
		Data struct{ Items []reminderHTTPItem }
	}
	r := want(call("GET", "?status=COMPLETED", a, "", ""), 200)
	if json.Unmarshal(r.body, &filtered) != nil || len(filtered.Data.Items) != 1 || filtered.Data.Items[0].ID != concurrentID {
		t.Fatal("status filter failed")
	}
	for i := 0; i < 2; i++ {
		r := want(call("DELETE", "/"+created.ID, a, "", ""), 204)
		if len(r.body) != 0 {
			t.Fatal("204 must have no body")
		}
	}
	want(call("POST", "", a, key, body), 409)
	want(call("POST", "/"+created.ID+"/complete", a, "", ""), 404)
	r = want(call("GET", "", a, "", ""), 200)
	if bytes.Contains(r.body, []byte(created.ID)) {
		t.Fatal("deleted tombstone exposed")
	}
	if !reflect.DeepEqual(before, reminderFinancialSnapshot(t, db)) {
		t.Fatal("reminder writes changed user/session/financial data")
	}
	t.Log("actual HTTP+Postgres+bearer: account isolation, no setup/AI, concurrent create dedup/completion, stable pagination, tombstone/replay protection and financial rows unchanged")
}

func reminderHTTPDatabase(t *testing.T, dsn string) *gorm.DB {
	t.Helper()
	ctx, cancel := context.WithTimeout(t.Context(), 20*time.Second)
	defer cancel()
	admin, err := postgres.Open(ctx, dsn)
	if err != nil {
		t.Fatal(err)
	}
	pool, err := admin.DB()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = pool.Close() })
	schema := "rantau_reminder_http_" + strings.ToLower(rand.Text()[:16])
	if err := admin.Exec(`CREATE SCHEMA "` + schema + `"`).Error; err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if err := admin.WithContext(ctx).Exec(`DROP SCHEMA "` + schema + `" CASCADE`).Error; err != nil {
			t.Error(err)
		}
	})
	settings, err := url.Parse(dsn)
	if err != nil {
		t.Fatal(err)
	}
	q := settings.Query()
	q.Set("search_path", schema)
	settings.RawQuery = q.Encode()
	db, err := postgres.Open(ctx, settings.String())
	if err != nil {
		t.Fatal(err)
	}
	dbpool, err := db.DB()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = dbpool.Close() })
	if _, err := database.Apply(ctx, db, false); err != nil {
		t.Fatal(err)
	}
	return db
}
func reminderHTTPSession(t *testing.T, db *gorm.DB, user string, expired bool) string {
	t.Helper()
	raw := make([]byte, 32)
	if _, err := rand.Read(raw); err != nil {
		t.Fatal(err)
	}
	token := base64.RawURLEncoding.EncodeToString(raw)
	hash := sha256.Sum256([]byte(token))
	until := time.Now().Add(time.Hour)
	if expired {
		until = time.Now().Add(-time.Minute)
	}
	s := entities.AuthSession{AccessTokenHash: hex.EncodeToString(hash[:]), AccessExpiresAt: until, ExpiresAt: time.Now().Add(2 * time.Hour)}
	if err := s.UserID.Scan(user); err != nil {
		t.Fatal(err)
	}
	if err := db.Create(&s).Error; err != nil {
		t.Fatal(err)
	}
	return token
}
func reminderUUID(t *testing.T) string {
	t.Helper()
	raw := make([]byte, 16)
	if _, err := rand.Read(raw); err != nil {
		t.Fatal(err)
	}
	raw[6] = (raw[6] & 15) | 64
	raw[8] = (raw[8] & 63) | 128
	return fmt.Sprintf("%x-%x-%x-%x-%x", raw[:4], raw[4:6], raw[6:8], raw[8:10], raw[10:])
}
func reminderFinancialSnapshot(t *testing.T, db *gorm.DB) map[string]string {
	t.Helper()
	result := map[string]string{}
	for _, table := range []string{"users", "auth_sessions", "financial_periods", "transactions", "obligations", "categories"} {
		var data string
		if err := db.Raw("SELECT COALESCE(jsonb_agg(to_jsonb(row) ORDER BY id),'[]'::jsonb)::text FROM " + table + " AS row").Row().Scan(&data); err != nil {
			t.Fatal(err)
		}
		result[table] = data
	}
	return result
}
