package auth

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestProfileRouteRequiresSession(t *testing.T) {
	router := gin.New()
	RegisterRoutes(router.Group("/api/v1"), &Service{})
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, httptest.NewRequest(http.MethodPatch, "/api/v1/auth/profile", nil))
	if rec.Code != http.StatusUnauthorized || rec.Header().Get("Cache-Control") != "no-store" {
		t.Fatalf("profile must require session with no-store: HTTP %d cache=%q", rec.Code, rec.Header().Get("Cache-Control"))
	}
}

func TestProfilePatchParsing(t *testing.T) {
	patch, err := decodeProfile(strings.NewReader(`{"name":"  Tony  ","city":"  Surabaya  ","timezone":"Asia/Makassar"}`))
	if err != nil || patch["name"] != "Tony" || patch["city"] != "Surabaya" || patch["timezone"] != "Asia/Makassar" {
		t.Fatalf("normalized patch=%v err=%v", patch, err)
	}
	for _, raw := range []string{`{"name":"A"}`, `{"city":"東京"}`, `{"timezone":"UTC"}`, `{"timezone":"Asia/Jayapura"}`} {
		if _, err := decodeProfile(strings.NewReader(raw)); err != nil {
			t.Fatalf("valid partial patch rejected: %s: %v", raw, err)
		}
	}
	for _, raw := range []string{`null`, `[]`, `{}`, `{"name":null}`, `{"name":true}`, `{"name":1}`, `{"name":" "}`, `{"name":"a\nb"}`, `{"city":""}`, `{"timezone":"Local"}`, `{"timezone":"+07:00"}`, `{"timezone":"Mars/City"}`, `{"timezone":"localtime"}`, `{"name":"a","name":"b"}`, `{"Name":"a"}`, `{"name":"a","user_id":"other"}`, `{"email":"new@example.test"}`, `{"password":"x"}`, `{"name":"a"} {}`, `{"name":"a"} rubbish`} {
		if _, err := decodeProfile(strings.NewReader(raw)); err == nil {
			t.Errorf("invalid profile accepted: %s", raw)
		}
	}
	for _, field := range []string{"name", "city"} {
		for _, n := range []int{100, 101} {
			raw, _ := json.Marshal(map[string]string{field: strings.Repeat("界", n)})
			_, err := decodeProfile(strings.NewReader(string(raw)))
			if (err == nil) != (n == 100) {
				t.Fatalf("Unicode length boundary %s/%d: %v", field, n, err)
			}
		}
	}
}
