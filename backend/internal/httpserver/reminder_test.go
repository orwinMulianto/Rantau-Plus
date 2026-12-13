package httpserver

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"rantauplus/backend/internal/modules/assistant"
	"rantauplus/backend/internal/modules/auth"
)

func TestReminderRoutesRequireSessionWithoutAIOrSetup(t *testing.T) {
	router := New(false, nil, nil, &auth.Service{}, nil, assistant.ChatLimit{})
	RegisterReminders(router, &auth.Service{}, nil)
	for _, tc := range []struct{ method, path string }{
		{http.MethodGet, "/api/v1/reminders"}, {http.MethodPost, "/api/v1/reminders"},
		{http.MethodPost, "/api/v1/reminders/00000000-0000-4000-8000-000000000001/complete"},
		{http.MethodDelete, "/api/v1/reminders/00000000-0000-4000-8000-000000000001"},
	} {
		rec := httptest.NewRecorder()
		router.ServeHTTP(rec, httptest.NewRequest(tc.method, tc.path, nil))
		if rec.Code != 401 || rec.Header().Get("Cache-Control") != "no-store" || rec.Header().Get("WWW-Authenticate") != "Bearer" || !strings.Contains(rec.Body.String(), "INVALID_SESSION") {
			t.Fatalf("%s %s status=%d cache=%q body=%s", tc.method, tc.path, rec.Code, rec.Header().Get("Cache-Control"), rec.Body.String())
		}
	}
}

func TestReminderRoutesHiddenWithoutAuth(t *testing.T) {
	router := New(true, nil, nil, nil, nil, assistant.ChatLimit{})
	RegisterReminders(router, nil, nil)
	for _, path := range []string{"/api/v1/reminders", "/api/v1/demo/reminders"} {
		rec := httptest.NewRecorder()
		router.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, path, nil))
		if rec.Code != 404 {
			t.Fatalf("public reminder route: %s %d", path, rec.Code)
		}
	}
}
