package food

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"rantauplus/backend/internal/integration/places"
	"rantauplus/backend/internal/modules/auth"
)

type loopbackTransport func(*http.Request) (*http.Response, error)

func (f loopbackTransport) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

// Exercises real HTTP -> handler -> service -> real Places client -> HTTP fake provider.
// Identity and limiter are fixtures: this is NOT real bearer/database acceptance.
func TestFoodHTTPToPlacesLoopback(t *testing.T) {
	var calls, mode atomic.Int32
	provider := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/v1/places:searchNearby" || r.Method != http.MethodPost || r.Header.Get("X-Goog-Api-Key") != "synthetic-offline-key" || !strings.Contains(r.Header.Get("X-Goog-FieldMask"), "places.attributions") {
			t.Error("bad provider endpoint, method, key or fieldmask")
		}
		var body struct {
			Count       int    `json:"maxResultCount"`
			Rank        string `json:"rankPreference"`
			Restriction struct {
				Circle struct {
					Radius int
					Center struct{ Latitude, Longitude float64 }
				}
			} `json:"locationRestriction"`
		}
		if json.NewDecoder(r.Body).Decode(&body) != nil || body.Count != 5 || body.Rank != "DISTANCE" || body.Restriction.Circle.Radius != 500 || body.Restriction.Circle.Center.Latitude != 0 || body.Restriction.Circle.Center.Longitude != 0 {
			t.Errorf("wrong provider request: %+v", body)
		}
		w.Header().Set("Content-Type", "application/json")
		switch mode.Load() {
		case 1:
			_, _ = io.WriteString(w, `{}`)
		case 2:
			_, _ = io.WriteString(w, `{} {}`)
		case 3:
			w.WriteHeader(503)
			_, _ = io.WriteString(w, `{"detail":"synthetic-offline-key private detail"}`)
		case 4:
			_, _ = io.WriteString(w, `{"places":[{"displayName":{"text":"broken"},"attributions":{}}]}`)
		default:
			_, _ = io.WriteString(w, `{"places":[{"displayName":{"text":"Unknown"},"attributions":null},{"displayName":{"text":"Match"},"formattedAddress":"Address","googleMapsUri":"https://maps.google.com/?q=match","currentOpeningHours":{"openNow":false},"priceLevel":"PRICE_LEVEL_INEXPENSIVE","priceRange":{"startPrice":{"currencyCode":"IDR","units":"100"}},"attributions":[{"provider":"Test","providerUri":"https://example.test"}]},{"displayName":{"text":"Expensive"},"priceRange":{"startPrice":{"currencyCode":"IDR","units":"100","nanos":1}}}]}`)
		}
	}))
	t.Cleanup(provider.Close)
	destination, err := url.Parse(provider.URL)
	if err != nil {
		t.Fatal(err)
	}
	original := http.DefaultTransport
	http.DefaultTransport = loopbackTransport(func(r *http.Request) (*http.Response, error) {
		if r.URL.Host != "places.googleapis.com" || r.URL.Scheme != "https" {
			return nil, errors.New("unexpected outbound target")
		}
		calls.Add(1)
		if mode.Load() == 5 {
			return nil, context.DeadlineExceeded
		}
		copy := r.Clone(r.Context())
		copy.URL.Scheme, copy.URL.Host, copy.Host = destination.Scheme, destination.Host, destination.Host
		return original.RoundTrip(copy)
	})
	t.Cleanup(func() { http.DefaultTransport = original })
	limited := false
	limiter := contractLimiter(func(_ context.Context, scope, account string, window time.Duration, count int) error {
		if scope != "food-recommendations:user" || account != "session-account" || window != time.Minute || count != 10 {
			t.Error("incorrect limiter contract")
		}
		if limited {
			return auth.ErrRateLimited
		}
		return nil
	})
	app := httptest.NewServer(contractRouter(NewService(places.New("synthetic-offline-key"), limiter)))
	t.Cleanup(app.Close)
	client := &http.Client{Transport: original, Timeout: 5 * time.Second}
	call := func(status int, code string) []byte {
		t.Helper()
		r, err := client.Get(app.URL + "/food?lat=0&lng=0&radius=500&budget=100")
		if err != nil {
			t.Fatal(err)
		}
		defer r.Body.Close()
		raw, err := io.ReadAll(r.Body)
		if err != nil {
			t.Fatal(err)
		}
		if r.StatusCode != status || r.Header.Get("Cache-Control") != "no-store" || code != "" && !strings.Contains(string(raw), code) || strings.Contains(string(raw), "synthetic-offline-key") || strings.Contains(string(raw), "private detail") {
			t.Fatalf("HTTP status=%d want=%d body=%s", r.StatusCode, status, raw)
		}
		return raw
	}
	var result struct{ Data Result }
	if err := json.Unmarshal(call(200, ""), &result); err != nil {
		t.Fatal(err)
	}
	items := result.Data.Items
	if len(items) != 2 || items[0].Name != "Match" || items[0].BudgetStatus != "potential_match" || items[0].PriceRange == nil || items[0].OpenNow == nil || *items[0].OpenNow || len(items[0].Attributions) != 1 || items[1].BudgetStatus != "unknown" || items[1].Attributions == nil || result.Data.Source.ID != "google_maps" || calls.Load() != 1 {
		t.Fatalf("lost filtering, prices, availability or attribution: %+v calls=%d", result, calls.Load())
	}
	for _, tc := range []struct {
		mode   int32
		status int
		code   string
	}{{1, 200, ""}, {2, 502, "FOOD_PROVIDER_ERROR"}, {3, 502, "FOOD_PROVIDER_ERROR"}, {4, 502, "FOOD_PROVIDER_ERROR"}, {5, 504, "FOOD_TIMEOUT"}} {
		mode.Store(tc.mode)
		old := calls.Load()
		raw := call(tc.status, tc.code)
		if calls.Load() != old+1 {
			t.Fatal("provider retry/refill or missing call")
		}
		if tc.mode == 1 && !strings.Contains(string(raw), `"items":[]`) {
			t.Fatalf("empty results not an array: %s", raw)
		}
	}
	limited = true
	old := calls.Load()
	call(429, "RATE_LIMITED")
	if calls.Load() != old {
		t.Fatal("quota rejection called provider")
	}
	t.Log("loopback HTTP handler/service/Places passed; identity and limiter seeded, no Google/DB/AI called")
}
