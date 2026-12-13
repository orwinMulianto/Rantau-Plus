package food

import (
	"context"
	"encoding/json"
	"errors"
	"math"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"rantauplus/backend/internal/integration/places"
	"rantauplus/backend/internal/modules/assistant"
	"rantauplus/backend/internal/modules/auth"
)

type contractFinder func(context.Context, string, *assistant.Location, places.SearchOptions) ([]assistant.Place, error)

func (f contractFinder) FindFoodWithOptions(ctx context.Context, area string, loc *assistant.Location, opts places.SearchOptions) ([]assistant.Place, error) {
	return f(ctx, area, loc, opts)
}

type contractLimiter func(context.Context, string, string, time.Duration, int) error

func (f contractLimiter) Allow(ctx context.Context, scope, account string, window time.Duration, limit int) error {
	return f(ctx, scope, account, window, limit)
}

// This fixture seeds handler identity only. Real bearer/session validation is tested
// separately by router tests and the explicitly opt-in PostgreSQL test.
func contractRouter(service *Service) http.Handler {
	r := gin.New()
	r.GET("/food", func(c *gin.Context) {
		c.Header("Cache-Control", "no-store")
		c.Set("rantauplus.auth.identity", auth.Identity{Account: auth.Account{ID: "session-account"}, SessionID: "session-id"})
		searchHandler(c, service)
	})
	return r
}

func TestHandlerInvalidQueriesDoNotConsumeQuota(t *testing.T) {
	limiterCalls, finderCalls := 0, 0
	svc := NewService(contractFinder(func(context.Context, string, *assistant.Location, places.SearchOptions) ([]assistant.Place, error) {
		finderCalls++
		return nil, nil
	}), contractLimiter(func(context.Context, string, string, time.Duration, int) error { limiterCalls++; return nil }))
	router := contractRouter(svc)
	for _, query := range []string{
		"", "lat=0", "lng=0", "lat=&lng=0", "lat=0&lng=", "lat=NaN&lng=0", "lat=Inf&lng=0", "lat=0&lng=-Inf", "lat=91&lng=0", "lat=-91&lng=0", "lat=0&lng=181", "lat=0&lng=-181", "lat=0&lng=0&radius=", "lat=0&lng=0&radius=0", "lat=0&lng=0&radius=499", "lat=0&lng=0&radius=5001", "lat=0&lng=0&radius=2000.0", "lat=0&lng=0&radius=%2B2000", "lat=0&lng=0&budget=", "lat=0&lng=0&budget=0", "lat=0&lng=0&budget=-1", "lat=0&lng=0&budget=1.0", "lat=0&lng=0&budget=1e3", "lat=0&lng=0&budget=%2B1", "lat=0&lng=0&budget=1,000", "lat=0&lng=0&budget=9223372036854775808", "lat=0&lng=0&user_id=other", "lat=0&lng=0&limit=20", "lat=0&lng=0&lng=1", "lat=0&lng=0&radius=500&radius=1000", "lat=0&lng=0&budget=1&budget=2", "lat=%zz&lng=0", "lat=0&lng=0;budget=1", "lat=0&lng=0&budget=" + strings.Repeat("1", 4096),
	} {
		req := httptest.NewRequest(http.MethodGet, "/food", nil)
		req.URL.RawQuery = query
		rec := httptest.NewRecorder()
		router.ServeHTTP(rec, req)
		if rec.Code != 400 || !strings.Contains(rec.Body.String(), "INVALID_FOOD_QUERY") || rec.Header().Get("Cache-Control") != "no-store" || limiterCalls != 0 || finderCalls != 0 {
			t.Fatalf("query=%q status=%d limiter=%d finder=%d body=%s", query, rec.Code, limiterCalls, finderCalls, rec.Body.String())
		}
	}
}

func TestHandlerValidBoundariesReachFinderOnce(t *testing.T) {
	for _, tc := range []struct {
		raw      string
		lat, lng float64
		radius   int
		budget   *int64
	}{
		{"lat=0&lng=0", 0, 0, 2000, nil},
		{"lat=-90&lng=-180&radius=500&budget=1", -90, -180, 500, int64ptr(1)},
		{"lat=90&lng=180&radius=5000&budget=9223372036854775807", 90, 180, 5000, int64ptr(math.MaxInt64)},
	} {
		lc, fc := 0, 0
		finder := contractFinder(func(ctx context.Context, area string, loc *assistant.Location, options places.SearchOptions) ([]assistant.Place, error) {
			fc++
			if lc != 1 || ctx.Err() != nil || area != "" || loc == nil || *loc.Latitude != tc.lat || *loc.Longitude != tc.lng || options.RadiusMeters != tc.radius || options.MaxResults != 5 {
				t.Fatal("query/session/limiter/finder contract lost")
			}
			return []assistant.Place{{Name: "A", MapsURL: "https://maps.google.com/?q=a", Attributions: json.RawMessage(`[{"provider":"attribution"}]`)}, {Name: "B"}}, nil
		})
		limiter := contractLimiter(func(_ context.Context, scope, account string, window time.Duration, count int) error {
			lc++
			if scope != "food-recommendations:user" || account != "session-account" || window != time.Minute || count != 10 {
				t.Fatal("limiter does not scope session account")
			}
			return nil
		})
		rec := httptest.NewRecorder()
		contractRouter(NewService(finder, limiter)).ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/food?"+tc.raw, nil))
		var result struct{ Data Result }
		if err := json.Unmarshal(rec.Body.Bytes(), &result); err != nil {
			t.Fatal(err)
		}
		q := result.Data.Query
		if rec.Code != 200 || lc != 1 || fc != 1 || q.Latitude != tc.lat || q.Longitude != tc.lng || q.RadiusMeters != tc.radius || (q.Budget == nil) != (tc.budget == nil) || q.Budget != nil && *q.Budget != *tc.budget || len(result.Data.Items) != 2 || result.Data.Source.ID != "google_maps" || result.Data.Notice == "" {
			t.Fatalf("response contract: %s", rec.Body.String())
		}
		if tc.budget == nil && (result.Data.Items[0].BudgetStatus != "not_filtered" || result.Data.Items[1].Name != "B") {
			t.Fatal("unfiltered provider order changed")
		}
		var raw struct {
			Data struct{ Items []map[string]json.RawMessage }
		}
		if err := json.Unmarshal(rec.Body.Bytes(), &raw); err != nil {
			t.Fatal(err)
		}
		for _, field := range []string{"address", "open_now", "price_range", "price_level", "attributions", "maps_url", "budget_status"} {
			if _, ok := raw.Data.Items[1][field]; !ok {
				t.Fatalf("optional field missing: %s", field)
			}
		}
	}
}

func TestHandlerFailureClassificationAndHygiene(t *testing.T) {
	for _, tc := range []struct {
		name                  string
		limiterErr, finderErr error
		status                int
		code                  string
		calls                 int
	}{
		{"limit", auth.ErrRateLimited, nil, 429, "RATE_LIMITED", 0},
		{"db", errors.New("private-key database detail"), nil, 500, "FOOD_ERROR", 0},
		{"missingkey", nil, places.ErrNotConfigured, 503, "FOOD_UNAVAILABLE", 1},
		{"provider", nil, places.ErrProviderFailure, 502, "FOOD_PROVIDER_ERROR", 1},
		{"malformed", nil, places.ErrInvalidResponse, 502, "FOOD_PROVIDER_ERROR", 1},
		{"timeout", nil, places.ErrTimeout, 504, "FOOD_TIMEOUT", 1},
		{"deadline", nil, context.DeadlineExceeded, 504, "FOOD_TIMEOUT", 1},
		{"cancel", nil, context.Canceled, 408, "FOOD_CANCELLED", 1},
		{"internal", nil, errors.New("private-key upstream detail"), 500, "FOOD_ERROR", 1},
	} {
		t.Run(tc.name, func(t *testing.T) {
			fc := 0
			finder := contractFinder(func(context.Context, string, *assistant.Location, places.SearchOptions) ([]assistant.Place, error) {
				fc++
				return nil, tc.finderErr
			})
			limiter := contractLimiter(func(context.Context, string, string, time.Duration, int) error { return tc.limiterErr })
			rec := httptest.NewRecorder()
			contractRouter(NewService(finder, limiter)).ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/food?lat=0&lng=0", nil))
			if rec.Code != tc.status || fc != tc.calls || !strings.Contains(rec.Body.String(), tc.code) || strings.Contains(rec.Body.String(), "private-key") || strings.Contains(rec.Body.String(), "detail") || rec.Header().Get("Cache-Control") != "no-store" {
				t.Fatalf("status=%d calls=%d body=%s", rec.Code, fc, rec.Body.String())
			}
			if tc.status == 429 && rec.Header().Get("Retry-After") != "60" {
				t.Fatal("missing retry hint")
			}
		})
	}
}

func TestSemanticMoneyCasesThroughService(t *testing.T) {
	for _, tc := range []struct {
		name    string
		price   *assistant.PriceRange
		status  string
		include bool
	}{
		{"missing", nil, "unknown", true}, {"no start", &assistant.PriceRange{}, "unknown", true},
		{"one below", money("99", 999999999, "IDR"), "potential_match", true}, {"exact", money("100", 0, "IDR"), "potential_match", true},
		{"nano above", money("100", 1, "IDR"), "", false}, {"zero", money("0", 0, "IDR"), "potential_match", true},
		{"negative nanos", money("99", -1, "IDR"), "unknown", true},
		{"end currency", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: 1}, End: &assistant.Money{Currency: "USD", Units: 2}}, "unknown", true},
		{"end negative", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: 1}, End: &assistant.Money{Currency: "IDR", Units: -1}}, "unknown", true},
		{"end nanos", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: 1}, End: &assistant.Money{Currency: "IDR", Units: 2, Nanos: 1000000000}}, "unknown", true},
		{"same units inverted nanos", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: 1, Nanos: 2}, End: &assistant.Money{Currency: "IDR", Units: 1, Nanos: 1}}, "unknown", true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			r, err := NewService(&finderFake{places: []assistant.Place{{Name: "place", PriceRange: tc.price}}}, limiterFake{}).Search(context.Background(), "account", Query{RadiusMeters: 2000, Budget: int64ptr(100)})
			if err != nil || (len(r.Items) == 1) != tc.include || tc.include && r.Items[0].BudgetStatus != tc.status {
				t.Fatalf("result=%+v err=%v", r, err)
			}
		})
	}
	for _, raw := range []string{`{}`, `true`, `[`, `"text"`} {
		_, err := NewService(&finderFake{places: []assistant.Place{{Name: "place", Attributions: json.RawMessage(raw)}}}, limiterFake{}).Search(context.Background(), "acct", Query{RadiusMeters: 2000})
		if !errors.Is(err, places.ErrInvalidResponse) {
			t.Fatalf("bad attributions accepted: %s", raw)
		}
	}
}
