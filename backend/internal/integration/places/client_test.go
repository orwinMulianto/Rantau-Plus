package places

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"math"
	"net/http"
	"strings"
	"testing"
	"time"

	"rantauplus/backend/internal/modules/assistant"
)

type transportFunc func(*http.Request) (*http.Response, error)

func (f transportFunc) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

func fakeResponse(body string) *http.Response {
	return &http.Response{StatusCode: http.StatusOK, Body: io.NopCloser(strings.NewReader(body)), Header: make(http.Header)}
}

func TestFindFoodDefaultsPreserveTextAndNearbyContracts(t *testing.T) {
	lat, lng := -7.2, 112.7
	for _, tc := range []struct {
		area, method string
		loc          *assistant.Location
	}{
		{"UNAIR", "searchText", nil},
		{"", "searchNearby", &assistant.Location{Latitude: &lat, Longitude: &lng}},
	} {
		t.Run(tc.method, func(t *testing.T) {
			c := New("test")
			c.http.Transport = transportFunc(func(r *http.Request) (*http.Response, error) {
				var body map[string]any
				if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
					t.Fatal(err)
				}
				if r.URL.Scheme != "https" || r.URL.Host != "places.googleapis.com" || r.URL.Path != "/v1/places:"+tc.method {
					t.Fatalf("unexpected URL %s", r.URL)
				}
				if r.Header.Get("X-Goog-Api-Key") != "test" || r.Header.Get("Content-Type") != "application/json" {
					t.Fatalf("headers: %v", r.Header)
				}
				if r.Header.Get("X-Goog-FieldMask") != "places.displayName,places.formattedAddress,places.googleMapsUri,places.currentOpeningHours.openNow,places.priceLevel,places.priceRange,places.attributions" {
					t.Fatalf("field mask: %q", r.Header.Get("X-Goog-FieldMask"))
				}
				if body["languageCode"] != "id" || body["regionCode"] != "ID" {
					t.Fatalf("locale payload: %#v", body)
				}
				if tc.method == "searchText" {
					if body["textQuery"] != "tempat makan di UNAIR" || body["pageSize"] != float64(5) {
						t.Fatalf("text defaults: %#v", body)
					}
				} else {
					circle := body["locationRestriction"].(map[string]any)["circle"].(map[string]any)
					if body["maxResultCount"] != float64(5) || circle["radius"] != float64(2000) || body["rankPreference"] != "DISTANCE" {
						t.Fatalf("nearby defaults: %#v", body)
					}
				}
				return fakeResponse(`{"places":[{"displayName":{"text":"Warung contoh"},"formattedAddress":"Alamat","googleMapsUri":"https://maps.example/1","currentOpeningHours":{"openNow":true},"priceLevel":"PRICE_LEVEL_INEXPENSIVE","priceRange":{"startPrice":{"currencyCode":"IDR","units":"20000","nanos":12},"endPrice":{"currencyCode":"IDR","units":"30000","nanos":34}},"attributions":[{"provider":"Maps"}]}]}`), nil
			})
			cards, err := c.FindFood(context.Background(), tc.area, tc.loc)
			if err != nil || len(cards) != 1 {
				t.Fatalf("places = %+v, %v", cards, err)
			}
			p := cards[0]
			if p.Name != "Warung contoh" || p.Address != "Alamat" || p.MapsURL != "https://maps.example/1" || p.OpenNow == nil || !*p.OpenNow || p.PriceLevel != "PRICE_LEVEL_INEXPENSIVE" || p.PriceRange.Start.Units != 20000 || p.PriceRange.Start.Nanos != 12 || p.PriceRange.End.Nanos != 34 || string(p.Attributions) != `[{"provider":"Maps"}]` {
				t.Fatalf("fields lost: %+v", p)
			}
		})
	}
}

func TestFindFoodWithOptionsUsesRadiusAndCount(t *testing.T) {
	lat, lng := 0.0, 0.0
	c := New("test")
	c.http.Transport = transportFunc(func(r *http.Request) (*http.Response, error) {
		var body map[string]any
		_ = json.NewDecoder(r.Body).Decode(&body)
		circle := body["locationRestriction"].(map[string]any)["circle"].(map[string]any)
		if circle["radius"] != float64(4321) || body["maxResultCount"] != float64(17) {
			t.Fatalf("options ignored: %#v", body)
		}
		return fakeResponse(`{}`), nil
	})
	got, err := c.FindFoodWithOptions(context.Background(), "", &assistant.Location{Latitude: &lat, Longitude: &lng}, SearchOptions{RadiusMeters: 4321, MaxResults: 17})
	if err != nil || got == nil || len(got) != 0 {
		t.Fatalf("empty result = %#v, %v", got, err)
	}
}

func TestFindFoodWithOptionsRejectsInvalidBeforeCall(t *testing.T) {
	for _, tc := range []struct {
		name, area string
		lat, lng   *float64
		opt        SearchOptions
	}{
		{"negative radius", "", ptrFloat(1), ptrFloat(2), SearchOptions{RadiusMeters: -1}},
		{"oversize radius", "", ptrFloat(1), ptrFloat(2), SearchOptions{RadiusMeters: 50001}},
		{"negative count", "", ptrFloat(1), ptrFloat(2), SearchOptions{MaxResults: -1}},
		{"oversize count", "", ptrFloat(1), ptrFloat(2), SearchOptions{MaxResults: 21}},
		{"missing coordinates", "", nil, ptrFloat(2), SearchOptions{}},
		{"latitude out of range", "", ptrFloat(91), ptrFloat(2), SearchOptions{}},
		{"longitude out of range", "", ptrFloat(1), ptrFloat(181), SearchOptions{}},
		{"nan with area", "x", ptrFloat(math.NaN()), ptrFloat(2), SearchOptions{}},
		{"infinite longitude", "", ptrFloat(1), ptrFloat(math.Inf(1)), SearchOptions{}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			c := New("test")
			calls := 0
			c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { calls++; return fakeResponse(`{}`), nil })
			_, err := c.FindFoodWithOptions(context.Background(), tc.area, optionalLocation(tc.lat, tc.lng), tc.opt)
			if !errors.Is(err, ErrInvalidRequest) || calls != 0 {
				t.Fatalf("err=%v calls=%d", err, calls)
			}
		})
	}
}

func TestFindFoodWithOptionsMissingKeyAndPreCanceledDoNotCall(t *testing.T) {
	lat, lng := 0.0, 0.0
	for _, key := range []string{"", "test"} {
		c := New(key)
		calls := 0
		c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { calls++; return fakeResponse(`{}`), nil })
		ctx := context.Background()
		if key != "" {
			canceled, cancel := context.WithCancel(ctx)
			cancel()
			ctx = canceled
		}
		_, err := c.FindFoodWithOptions(ctx, "", &assistant.Location{Latitude: &lat, Longitude: &lng}, SearchOptions{})
		if err == nil || calls != 0 {
			t.Fatalf("key=%q err=%v calls=%d", key, err, calls)
		}
	}
}

func TestFindFoodRejectsMalformedAndOversizedResponses(t *testing.T) {
	for _, body := range []string{`null`, `[]`, `{ } {}`, `{`, `{} ` + strings.Repeat("x", (1<<20)), `{} ` + strings.Repeat(" ", 1<<20)} {
		c := New("test")
		c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { return fakeResponse(body), nil })
		if _, err := c.FindFood(context.Background(), "x", nil); err == nil {
			t.Fatalf("accepted response body len=%d", len(body))
		}
	}
}

func TestFindFoodProviderFailuresAreGeneric(t *testing.T) {
	for _, status := range []int{http.StatusBadGateway, http.StatusFound} {
		c := New("private-key")
		c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) {
			return &http.Response{StatusCode: status, Body: io.NopCloser(strings.NewReader("secret provider detail private-key")), Header: make(http.Header)}, nil
		})
		_, err := c.FindFood(context.Background(), "query", nil)
		if !errors.Is(err, ErrProviderFailure) || strings.Contains(err.Error(), "secret") || strings.Contains(err.Error(), "private-key") {
			t.Fatalf("status=%d leaked/incorrect error: %v", status, err)
		}
	}
}

func TestFindFoodTransportTimeoutAndCancellationClassification(t *testing.T) {
	c := New("test")
	c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { return nil, context.DeadlineExceeded })
	_, err := c.FindFood(context.Background(), "query", nil)
	if !errors.Is(err, ErrTimeout) {
		t.Fatalf("timeout error = %v", err)
	}
	c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { return nil, context.Canceled })
	_, err = c.FindFood(context.Background(), "query", nil)
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("cancel error = %v", err)
	}
}

func TestFindFoodNullPlacesNormalizesToEmpty(t *testing.T) {
	c := New("test")
	c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { return fakeResponse(`{"places":null}`), nil })
	got, err := c.FindFood(context.Background(), "query", nil)
	if err != nil || got == nil || len(got) != 0 {
		t.Fatalf("places = %#v, %v", got, err)
	}
}

type timeoutFailure struct{}

func (timeoutFailure) Error() string   { return "private-key upstream timeout" }
func (timeoutFailure) Timeout() bool   { return true }
func (timeoutFailure) Temporary() bool { return false }

type failingBody struct {
	err    error
	closed bool
}

func (b *failingBody) Read([]byte) (int, error) { return 0, b.err }
func (b *failingBody) Close() error             { b.closed = true; return nil }

func TestFindFoodBodyErrorsPreserveClassification(t *testing.T) {
	for _, tc := range []struct {
		name          string
		failure, want error
	}{
		{"cancelled while reading", context.Canceled, context.Canceled},
		{"deadline while reading", context.DeadlineExceeded, ErrTimeout},
		{"body network timeout", timeoutFailure{}, ErrTimeout},
		{"broken body", errors.New("private-key upstream detail"), ErrProviderFailure},
	} {
		t.Run(tc.name, func(t *testing.T) {
			body := &failingBody{err: tc.failure}
			c := New("private-key")
			c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { return &http.Response{StatusCode: 200, Body: body}, nil })
			cards, err := c.FindFood(context.Background(), "query", nil)
			if cards != nil || !errors.Is(err, tc.want) || !body.closed {
				t.Fatalf("error=%v want=%v body closed=%t cards=%v", err, tc.want, body.closed, cards)
			}
			if errors.Is(tc.failure, context.DeadlineExceeded) && !errors.Is(err, context.DeadlineExceeded) {
				t.Fatal("deadline identity lost")
			}
			if strings.Contains(err.Error(), "private-key") || strings.Contains(err.Error(), "upstream detail") {
				t.Fatal("raw error leaked")
			}
		})
	}
}

func TestFindFoodRequestDeadlinePreservesContext(t *testing.T) {
	c := New("test")
	c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { return nil, context.DeadlineExceeded })
	_, err := c.FindFood(context.Background(), "query", nil)
	if !errors.Is(err, ErrTimeout) || !errors.Is(err, context.DeadlineExceeded) {
		t.Fatalf("deadline identity lost: %v", err)
	}
}

func TestFindFoodTransportErrorsDoNotLeakDetails(t *testing.T) {
	for _, tc := range []struct{ failure, want error }{
		{timeoutFailure{}, ErrTimeout},
		{errors.New("private-key transport details"), ErrProviderFailure},
	} {
		c := New("private-key")
		calls := 0
		c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) { calls++; return nil, tc.failure })
		_, err := c.FindFood(context.Background(), "query", nil)
		if calls != 1 || !errors.Is(err, tc.want) || strings.Contains(err.Error(), "private-key") {
			t.Fatalf("incorrect or unsafe transport error: calls=%d err=%v", calls, err)
		}
	}
}

func TestFindFoodDoesNotFollowRedirect(t *testing.T) {
	c := New("test")
	calls := 0
	c.http.Transport = transportFunc(func(*http.Request) (*http.Response, error) {
		calls++
		return &http.Response{StatusCode: http.StatusFound, Header: http.Header{"Location": []string{"https://untrusted.example/leak"}}, Body: io.NopCloser(strings.NewReader(""))}, nil
	})
	_, err := c.FindFood(context.Background(), "query", nil)
	if calls != 1 || !errors.Is(err, ErrProviderFailure) {
		t.Fatalf("redirect followed: calls=%d err=%v", calls, err)
	}
	if c.http.Timeout != 6*time.Second {
		t.Fatal("default provider timeout changed")
	}
}

func TestFindFoodTextOptionsAndBoundaries(t *testing.T) {
	for _, tc := range []struct {
		area          string
		lat, lng      float64
		radius, count int
	}{
		{"UNAIR", 0, 0, 0, 7},
		{"", -90, -180, 1, 1},
		{"", 90, 180, 50000, 20},
	} {
		c := New("test")
		calls := 0
		c.http.Transport = transportFunc(func(r *http.Request) (*http.Response, error) {
			calls++
			var payload map[string]any
			if err := json.NewDecoder(r.Body).Decode(&payload); err != nil {
				t.Fatal(err)
			}
			if tc.area != "" {
				if payload["pageSize"] != float64(tc.count) || payload["textQuery"] != "tempat makan di UNAIR" {
					t.Fatalf("text options ignored: %v", payload)
				}
			} else {
				circle := payload["locationRestriction"].(map[string]any)["circle"].(map[string]any)
				center := circle["center"].(map[string]any)
				if circle["radius"] != float64(tc.radius) || payload["maxResultCount"] != float64(tc.count) || center["latitude"] != tc.lat || center["longitude"] != tc.lng {
					t.Fatalf("boundary options not sent: %v", payload)
				}
			}
			return fakeResponse(" \n {\"places\":[{\"displayName\":{\"text\":\"\"}},{\"displayName\":{\"text\":\"Named\"}}]} \n"), nil
		})
		got, err := c.FindFoodWithOptions(context.Background(), tc.area, &assistant.Location{Latitude: &tc.lat, Longitude: &tc.lng}, SearchOptions{RadiusMeters: tc.radius, MaxResults: tc.count})
		if err != nil || calls != 1 || len(got) != 1 || got[0].Name != "Named" || got[0].PriceRange != nil || got[0].OpenNow != nil {
			t.Fatalf("boundary/optional fields failed: got=%+v calls=%d err=%v", got, calls, err)
		}
	}
}

func ptrFloat(v float64) *float64 { return &v }
func optionalLocation(lat, lng *float64) *assistant.Location {
	if lat == nil && lng == nil {
		return nil
	}
	return &assistant.Location{Latitude: lat, Longitude: lng}
}
