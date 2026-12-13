package food

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"rantauplus/backend/internal/modules/auth"
)

func TestParseQueryStrict(t *testing.T) {
	for _, raw := range []string{"lat=0&lng=0&lat=1", "lat=0&lng=0&x=1", "lat=0&lng=0&budget=+1", "lat=0&lng=0&radius=2e3", "lat=0&lng=0&budget=9223372036854775808", "lat=%zz&lng=0"} {
		if _, err := parseQuery(raw); !errors.Is(err, ErrInvalidQuery) {
			t.Errorf("parseQuery(%q) error=%v", raw, err)
		}
	}
	q, err := parseQuery("lat=0&lng=0")
	if err != nil || q.RadiusMeters != 2000 {
		t.Fatalf("default query=%+v err=%v", q, err)
	}
}

func TestFoodRouteNoStoreBeforeSession(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	api := r.Group("/api/v1")
	RegisterRoutes(api, &auth.Service{}, NewService(nil, nil))
	req := httptest.NewRequest(http.MethodGet, "/api/v1/food/recommendations?lat=0&lng=0", nil)
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)
	if w.Header().Get("Cache-Control") != "no-store" {
		t.Fatalf("Cache-Control=%q", w.Header().Get("Cache-Control"))
	}
	if w.Code == http.StatusOK {
		t.Fatal("unauthenticated route unexpectedly succeeded")
	}
}

func TestSearchLimiterFailureFailsClosed(t *testing.T) {
	finder := &finderFake{}
	svc := NewService(finder, limiterFake{err: errors.New("db")})
	_, err := svc.Search(context.Background(), "acct", Query{Latitude: 0, Longitude: 0, RadiusMeters: 2000})
	if err == nil || finder.calls != 0 {
		t.Fatalf("err=%v calls=%d", err, finder.calls)
	}
}
