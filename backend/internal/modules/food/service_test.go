package food

import (
	"context"
	"errors"
	"math"
	"strconv"
	"testing"
	"time"

	"rantauplus/backend/internal/integration/places"
	"rantauplus/backend/internal/modules/assistant"
)

type finderFake struct {
	places []assistant.Place
	calls  int
}

func (f *finderFake) FindFoodWithOptions(context.Context, string, *assistant.Location, places.SearchOptions) ([]assistant.Place, error) {
	f.calls++
	return f.places, nil
}

type limiterFake struct{ err error }

func (l limiterFake) Allow(context.Context, string, string, time.Duration, int) error { return l.err }

func money(units string, nanos int32, currency string) *assistant.PriceRange {
	return &assistant.PriceRange{Start: &assistant.Money{Currency: currency, Units: parseUnits(units), Nanos: int(nanos)}}
}
func parseUnits(s string) int64 { n, _ := strconv.ParseInt(s, 10, 64); return n }

func TestSearchBudgetFiltersAndKeepsUnknownLast(t *testing.T) {
	finder := &finderFake{places: []assistant.Place{
		{Name: "unknown"},
		{Name: "over", PriceRange: money("101", 0, "IDR")},
		{Name: "match", PriceRange: money("100", 0, "IDR")},
	}}
	svc := NewService(finder, limiterFake{})
	result, err := svc.Search(context.Background(), "account", Query{Latitude: 0, Longitude: 0, RadiusMeters: 2000, Budget: int64ptr(100)})
	if err != nil {
		t.Fatal(err)
	}
	if len(result.Items) != 2 || result.Items[0].Name != "match" || result.Items[0].BudgetStatus != "potential_match" || result.Items[1].Name != "unknown" || result.Items[1].BudgetStatus != "unknown" {
		t.Fatalf("unexpected results: %#v", result.Items)
	}
	if finder.calls != 1 {
		t.Fatalf("provider calls = %d, want 1", finder.calls)
	}
}

func TestSearchRejectsInvalidQueryBeforeLimiterOrFinder(t *testing.T) {
	finder := &finderFake{}
	limiter := &countingLimiter{}
	svc := NewService(finder, limiter)
	_, err := svc.Search(context.Background(), "account", Query{Latitude: math.NaN(), Longitude: 0, RadiusMeters: 2000})
	if !errors.Is(err, ErrInvalidQuery) {
		t.Fatalf("error = %v, want ErrInvalidQuery", err)
	}
	if limiter.calls != 0 || finder.calls != 0 {
		t.Fatalf("calls limiter=%d finder=%d", limiter.calls, finder.calls)
	}
}

type countingLimiter struct{ calls int }

func (l *countingLimiter) Allow(context.Context, string, string, time.Duration, int) error {
	l.calls++
	return nil
}

func int64ptr(v int64) *int64 { return &v }

func TestBudgetUsesExactMoneyAndTreatsInvalidRangesAsUnknown(t *testing.T) {
	budget := int64(math.MaxInt64)
	cases := []struct {
		name    string
		price   *assistant.PriceRange
		status  string
		include bool
	}{
		{"max exact", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: math.MaxInt64}}, "potential_match", true},
		{"fraction over threshold", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: math.MaxInt64, Nanos: 1}}, "", false},
		{"negative", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: -1}}, "unknown", true},
		{"bad nanos", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: 1, Nanos: 1_000_000_000}}, "unknown", true},
		{"inverted", &assistant.PriceRange{Start: &assistant.Money{Currency: "IDR", Units: 10}, End: &assistant.Money{Currency: "IDR", Units: 9}}, "unknown", true},
		{"non IDR", &assistant.PriceRange{Start: &assistant.Money{Currency: "USD", Units: 1}}, "unknown", true},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			_, status, include, err := toItem(assistant.Place{PriceRange: tc.price}, &budget)
			if err != nil || status != tc.status || include != tc.include {
				t.Fatalf("status=%q include=%t err=%v", status, include, err)
			}
		})
	}
}

func TestSearchCancellationDoesNotCallLimiterOrFinder(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	cancel()
	limiter := &countingLimiter{}
	finder := &finderFake{}
	_, err := NewService(finder, limiter).Search(ctx, "acct", Query{Latitude: 0, Longitude: 0, RadiusMeters: 2000})
	if err != context.Canceled || limiter.calls != 0 || finder.calls != 0 {
		t.Fatalf("err=%v limiter=%d finder=%d", err, limiter.calls, finder.calls)
	}
}
