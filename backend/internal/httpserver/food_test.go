package httpserver

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"rantauplus/backend/internal/modules/assistant"
	"rantauplus/backend/internal/modules/auth"
)

func TestFoodRouteIndependentOfAIAndSetupRequiresSession(t *testing.T) {
	router := New(false, nil, nil, &auth.Service{}, nil, assistant.ChatLimit{})
	for _, header := range []string{"", "Basic invalid", "Bearer invalid-token"} {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/food/recommendations?lat=0&lng=0", nil)
		req.Header.Set("Authorization", header)
		rec := httptest.NewRecorder()
		router.ServeHTTP(rec, req)
		if rec.Code != http.StatusUnauthorized || rec.Header().Get("Cache-Control") != "no-store" || rec.Header().Get("WWW-Authenticate") != "Bearer" || !strings.Contains(rec.Body.String(), "INVALID_SESSION") {
			t.Fatalf("food route must be personal without AI/setup: status=%d cache=%q body=%s", rec.Code, rec.Header().Get("Cache-Control"), rec.Body.String())
		}
	}
}

func TestFoodRouteHiddenWithoutAuth(t *testing.T) {
	router := New(true, nil, nil, nil, nil, assistant.ChatLimit{})
	for _, path := range []string{"/api/v1/food/recommendations", "/api/v1/demo/food/recommendations"} {
		rec := httptest.NewRecorder()
		router.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, path, nil))
		if rec.Code != http.StatusNotFound {
			t.Fatalf("unexpected public food route: %s = %d", path, rec.Code)
		}
	}
}
