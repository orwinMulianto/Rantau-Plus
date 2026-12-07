package auth

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestProfileInvalidBodyStopsBeforeStorage(t *testing.T) {
	for _, tc := range []struct {
		body, contentType string
		status            int
	}{
		{`{"name":"Valid"}`, "text/plain", 415},
		{`{"name":"Valid","name":"Other"}`, "application/json", 400},
		{`{"name":null}`, "application/json", 400},
		{`{"user_id":"other"}`, "application/json", 400},
		{`{"city":"` + strings.Repeat("x", 5000) + `"}`, "application/json", 400},
	} {
		router := gin.New()
		// Handler-only fixture: nil repository panics if invalid data reaches storage.
		router.PATCH("/profile", func(c *gin.Context) {
			c.Set(identityKey, Identity{Account: Account{ID: "synthetic"}})
			(&Service{}).profileHandler(c)
		})
		req := httptest.NewRequest(http.MethodPatch, "/profile", strings.NewReader(tc.body))
		req.Header.Set("Content-Type", tc.contentType)
		rec := httptest.NewRecorder()
		router.ServeHTTP(rec, req)
		if rec.Code != tc.status || !strings.Contains(rec.Body.String(), "INVALID_PROFILE") {
			t.Fatalf("invalid handler response: HTTP %d body=%s", rec.Code, rec.Body.String())
		}
	}
}
