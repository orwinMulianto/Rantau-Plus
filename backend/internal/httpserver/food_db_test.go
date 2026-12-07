package httpserver

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"reflect"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"gorm.io/gorm"

	"rantauplus/backend/database"
	"rantauplus/backend/database/entities"
	"rantauplus/backend/database/postgres"
	"rantauplus/backend/internal/integration/places"
	"rantauplus/backend/internal/modules/assistant"
	"rantauplus/backend/internal/modules/auth"
	"rantauplus/backend/internal/modules/food"
)

type foodTestTransport func(*http.Request) (*http.Response, error)

func (f foodTestTransport) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

// Opt-in: isolated schema, real sessions/limiter/router/HTTP and a loopback Places provider.
// Synthetic sessions exercise bearer validation, not login/token issuance or Google's data.
func TestFoodPersonalHTTPPostgres(t *testing.T) {
	dsn := os.Getenv("FOOD_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FOOD_TEST_DATABASE_URL to a disposable PostgreSQL database")
	}
	db := foodTestDB(t, dsn)
	now := time.Now()
	makeUser := func(email string) string {
		t.Helper()
		user := entities.User{Name: "Food test", Email: email, PasswordHash: "unused", EmailVerifiedAt: &now}
		if err := db.Create(&user).Error; err != nil {
			t.Fatal(err)
		}
		return user.ID.String()
	}
	owner, other := makeUser("food-owner@example.test"), makeUser("food-other@example.test")
	// Owner deliberately has no Financial Setup. Other account has financial data to protect.
	if err := db.Exec(`INSERT INTO financial_periods (user_id, start_date, next_income_date, opening_balance, reserve_amount)
		VALUES (?::text::uuid, CURRENT_DATE, CURRENT_DATE + 20, 900000, 50000)`, other).Error; err != nil {
		t.Fatal(err)
	}
	ownerA, ownerB := foodTestSession(t, db, owner, false), foodTestSession(t, db, owner, false)
	otherToken := foodTestSession(t, db, other, false)
	expired := foodTestSession(t, db, owner, true)
	revoked := foodTestSession(t, db, owner, false)
	hash := sha256.Sum256([]byte(revoked))
	if err := db.Exec("UPDATE auth_sessions SET revoked_at = now() WHERE access_token_hash = ?", hex.EncodeToString(hash[:])).Error; err != nil {
		t.Fatal(err)
	}
	sessions, err := auth.NewService(auth.NewRepository(db), bytes.Repeat([]byte{1}, 32), "")
	if err != nil {
		t.Fatal(err)
	}

	var calls, mode atomic.Int32
	provider := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost || r.URL.Path != "/v1/places:searchNearby" || r.Header.Get("X-Goog-Api-Key") != "food-synthetic-key" || !strings.Contains(r.Header.Get("X-Goog-FieldMask"), "places.attributions") {
			t.Error("Places request lost destination, method, key or attribution fields")
		}
		var payload struct {
			Count       int    `json:"maxResultCount"`
			Rank        string `json:"rankPreference"`
			Restriction struct {
				Circle struct {
					Radius int                                   `json:"radius"`
					Center struct{ Latitude, Longitude float64 } `json:"center"`
				} `json:"circle"`
			} `json:"locationRestriction"`
		}
		if json.NewDecoder(r.Body).Decode(&payload) != nil || payload.Count != 5 || payload.Rank != "DISTANCE" || payload.Restriction.Circle.Radius != 500 || payload.Restriction.Circle.Center.Latitude != 0 || payload.Restriction.Circle.Center.Longitude != 0 {
			t.Error("radius/count/coordinates/ranking not transmitted to provider")
		}
		w.Header().Set("Content-Type", "application/json")
		switch mode.Load() {
		case 1:
			w.WriteHeader(http.StatusServiceUnavailable)
			_, _ = io.WriteString(w, `{"private":"food-synthetic-key upstream detail"}`)
		case 2:
			_, _ = io.WriteString(w, `{"places":`)
		case 3:
			_, _ = io.WriteString(w, `{"places":[]}`)
		default:
			_, _ = io.WriteString(w, `{"places":[
				{"displayName":{"text":"Unknown"},"googleMapsUri":"https://maps.google.com/?q=unknown"},
				{"displayName":{"text":"Potential"},"formattedAddress":"Alamat sintetis","googleMapsUri":"https://maps.google.com/?q=potential","currentOpeningHours":{"openNow":false},"priceLevel":"PRICE_LEVEL_INEXPENSIVE","priceRange":{"startPrice":{"currencyCode":"IDR","units":"12000"}},"attributions":[{"provider":"Synthetic attribution","providerUri":"https://example.test"}]},
				{"displayName":{"text":"Over budget by one nano"},"priceRange":{"startPrice":{"currencyCode":"IDR","units":"12000","nanos":1}}}
			]}`)
		}
	}))
	t.Cleanup(provider.Close)
	destination, _ := url.Parse(provider.URL)
	originalTransport := http.DefaultTransport
	// No parallel tests in this package mutate DefaultTransport. The transport rejects all
	// non-Google destinations and forwards only to this test-owned loopback HTTP server.
	http.DefaultTransport = foodTestTransport(func(r *http.Request) (*http.Response, error) {
		if r.URL.Scheme != "https" || r.URL.Host != "places.googleapis.com" {
			return nil, errors.New("unexpected outbound destination")
		}
		calls.Add(1)
		if mode.Load() == 4 {
			return nil, context.DeadlineExceeded
		}
		copy := r.Clone(r.Context())
		copy.URL.Scheme, copy.URL.Host, copy.Host = destination.Scheme, destination.Host, destination.Host
		return originalTransport.RoundTrip(copy)
	})
	t.Cleanup(func() { http.DefaultTransport = originalTransport })
	finder := places.New("food-synthetic-key")
	server := httptest.NewServer(New(false, nil, nil, sessions, nil, assistant.ChatLimit{}, food.NewService(finder, sessions)))
	t.Cleanup(server.Close)
	client := server.Client()
	client.Timeout = 10 * time.Second
	call := func(base, token, query string, want int, code string) []byte {
		t.Helper()
		req, err := http.NewRequestWithContext(t.Context(), http.MethodGet, base+"/api/v1/food/recommendations?"+query, nil)
		if err != nil {
			t.Fatal(err)
		}
		if token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}
		resp, err := client.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		defer resp.Body.Close()
		raw, err := io.ReadAll(resp.Body)
		if err != nil {
			t.Fatal(err)
		}
		if resp.StatusCode != want || resp.Header.Get("Cache-Control") != "no-store" {
			t.Fatalf("HTTP status=%d want=%d cache=%q body=%s", resp.StatusCode, want, resp.Header.Get("Cache-Control"), raw)
		}
		if code != "" {
			var failure struct {
				Error struct{ Code, Message string }
			}
			if json.Unmarshal(raw, &failure) != nil || failure.Error.Code != code || failure.Error.Message == "" {
				t.Fatalf("bad error envelope: %s", raw)
			}
		}
		if want == 401 && resp.Header.Get("WWW-Authenticate") != "Bearer" {
			t.Fatal("missing bearer challenge")
		}
		if want == 429 && resp.Header.Get("Retry-After") == "" {
			t.Fatal("missing retry hint")
		}
		if bytes.Contains(raw, []byte("food-synthetic-key")) || bytes.Contains(raw, []byte("upstream detail")) || bytes.Contains(raw, []byte(token)) && token != "" {
			t.Fatal("private data reflected")
		}
		return raw
	}
	const query = "lat=0&lng=0&radius=500&budget=12000"
	before := foodFinancialSnapshot(t, db)
	for _, token := range []string{"", "invalid-token", expired, revoked} {
		call(server.URL, token, query, 401, "INVALID_SESSION")
	}
	call(server.URL, ownerA, query+"&user_id="+other, 400, "INVALID_FOOD_QUERY")
	call(server.URL, ownerA, query+"&budget=1", 400, "INVALID_FOOD_QUERY")
	if calls.Load() != 0 {
		t.Fatal("auth/validation caused provider call")
	}
	var response struct {
		Data struct {
			Items []struct {
				Name         string
				MapsURL      string                `json:"maps_url"`
				BudgetStatus string                `json:"budget_status"`
				PriceRange   *assistant.PriceRange `json:"price_range"`
				OpenNow      *bool                 `json:"open_now"`
				Attributions []json.RawMessage
			}
			Query struct {
				Latitude, Longitude float64
				Radius              int `json:"radius_m"`
				Budget              *int64
			}
			Source struct{ ID, Title string }
			Notice string
		}
	}
	if err := json.Unmarshal(call(server.URL, ownerA, query, 200, ""), &response); err != nil {
		t.Fatal(err)
	}
	items := response.Data.Items
	if len(items) != 2 || items[0].Name != "Potential" || items[0].BudgetStatus != "potential_match" || items[1].BudgetStatus != "unknown" || items[0].MapsURL == "" || items[0].PriceRange == nil || items[0].PriceRange.Start.Units != 12000 || items[0].OpenNow == nil || *items[0].OpenNow || len(items[0].Attributions) != 1 || items[1].Attributions == nil || response.Data.Query.Radius != 500 || response.Data.Query.Budget == nil || *response.Data.Query.Budget != 12000 || response.Data.Source.ID != "google_maps" || response.Data.Notice == "" {
		t.Fatalf("lost filtering, metadata or optional fields: %+v", response)
	}
	if calls.Load() != 1 {
		t.Fatal("not exactly one provider call")
	}
	for i := 1; i < 10; i++ {
		token := ownerA
		if i%2 == 1 {
			token = ownerB
		}
		call(server.URL, token, query, 200, "")
	}
	call(server.URL, ownerB, query, 429, "RATE_LIMITED")
	if calls.Load() != 10 {
		t.Fatal("sessions did not share quota or rejection called provider")
	}
	call(server.URL, otherToken, query, 200, "")
	if calls.Load() != 11 {
		t.Fatal("other account incorrectly shares quota")
	}
	for _, failure := range []struct {
		mode   int32
		status int
		code   string
	}{
		{1, 502, "FOOD_PROVIDER_ERROR"}, {2, 502, "FOOD_PROVIDER_ERROR"}, {4, 504, "FOOD_TIMEOUT"},
	} {
		mode.Store(failure.mode)
		old := calls.Load()
		call(server.URL, otherToken, query, failure.status, failure.code)
		if calls.Load() != old+1 {
			t.Fatal("provider failure retried or bypassed")
		}
	}
	mode.Store(3)
	raw := call(server.URL, otherToken, query, 200, "")
	var empty struct {
		Data struct{ Items []json.RawMessage }
	}
	if json.Unmarshal(raw, &empty) != nil || empty.Data.Items == nil || len(empty.Data.Items) != 0 {
		t.Fatalf("empty must be []: %s", raw)
	}
	unconfigured := httptest.NewServer(New(false, nil, nil, sessions, nil, assistant.ChatLimit{}, food.NewService(places.New(""), sessions)))
	t.Cleanup(unconfigured.Close)
	old := calls.Load()
	call(unconfigured.URL, otherToken, query, 503, "FOOD_UNAVAILABLE")
	if calls.Load() != old {
		t.Fatal("unconfigured provider made a call")
	}
	if !reflect.DeepEqual(before, foodFinancialSnapshot(t, db)) {
		t.Fatal("food search changed financial/user/session rows")
	}
	t.Log("real loopback HTTP+PostgreSQL: no AI/setup dependency; two sessions share quota; other account independent; financial/user/session snapshots unchanged; fake Google only")
}

func foodTestDB(t *testing.T, dsn string) *gorm.DB {
	t.Helper()
	ctx, cancel := context.WithTimeout(t.Context(), 20*time.Second)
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
	schema := "rantau_food_" + strings.ToLower(rand.Text()[:16])
	if err := admin.WithContext(ctx).Exec(`CREATE SCHEMA "` + schema + `"`).Error; err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if err := admin.WithContext(ctx).Exec(`DROP SCHEMA "` + schema + `" CASCADE`).Error; err != nil {
			t.Error(err)
			return
		}
		var exists bool
		if err := admin.WithContext(ctx).Raw("SELECT EXISTS(SELECT FROM information_schema.schemata WHERE schema_name = ?)", schema).Scan(&exists).Error; err != nil || exists {
			t.Errorf("schema cleanup failed: exists=%t err=%v", exists, err)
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

func foodTestSession(t *testing.T, db *gorm.DB, user string, expired bool) string {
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
	session := entities.AuthSession{AccessTokenHash: hex.EncodeToString(hash[:]), AccessExpiresAt: until, ExpiresAt: time.Now().Add(2 * time.Hour)}
	if err := session.UserID.Scan(user); err != nil {
		t.Fatal(err)
	}
	if err := db.Create(&session).Error; err != nil {
		t.Fatal(err)
	}
	return token
}

func foodFinancialSnapshot(t *testing.T, db *gorm.DB) map[string]string {
	t.Helper()
	result := map[string]string{}
	for _, table := range []string{"users", "auth_sessions", "financial_periods", "transactions", "obligations", "categories", "reminders"} {
		var raw string
		if err := db.Raw("SELECT COALESCE(jsonb_agg(to_jsonb(row) ORDER BY id), '[]'::jsonb)::text FROM " + table + " AS row").Row().Scan(&raw); err != nil {
			t.Fatal(err)
		}
		result[table] = raw
	}
	return result
}
