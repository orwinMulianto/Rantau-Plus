package finance

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
	domain "rantauplus/backend/internal/domain/finance"
	"rantauplus/backend/internal/modules/auth"
)

type savingsSummaryFunc func(context.Context, string, string) (*domain.Summary, error)

func (f savingsSummaryFunc) SummaryForAccount(ctx context.Context, id, timezone string) (*domain.Summary, error) {
	return f(ctx, id, timezone)
}

func savingsRequest(t *testing.T, reader savingsSummaryReader, identity *auth.Identity, body, contentType string) *httptest.ResponseRecorder {
	t.Helper()
	router := gin.New()
	router.POST("/simulation", func(c *gin.Context) {
		if identity != nil {
			c.Set("rantauplus.auth.identity", *identity) // Synthetic authenticated identity; real auth is covered by DB tests.
		}
	}, dailySpendingHandler(reader))
	req := httptest.NewRequestWithContext(t.Context(), http.MethodPost, "/simulation", strings.NewReader(body))
	req.Header.Set("Content-Type", contentType)
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)
	return rec
}

func TestDailySpendingHandlerRejectsInvalidBody(t *testing.T) {
	identity := auth.Identity{Account: auth.Account{ID: "account-owner", Timezone: "Asia/Jakarta"}}
	reader := savingsSummaryFunc(func(context.Context, string, string) (*domain.Summary, error) {
		t.Error("invalid body must not read account data")
		return nil, nil
	})
	for _, body := range []string{
		``, `{`, `null`, `[]`, `65000`, `{}`, `{"daily_spending":null}`,
		`{"daily_spending":0}`, `{"daily_spending":-1}`, `{"daily_spending":1.5}`,
		`{"daily_spending":"65000"}`, `{"daily_spending":true}`,
		`{"daily_spending":9223372036854775808}`,
		`{"daily_spending":65000} {}`, `{"daily_spending":65000} false`,
		`{"daily_spending":65000,"user_id":"victim"}`,
		`{"daily_spending":65000,"available_funds":999999}`,
		`{"daily_spending":65000,"timezone":"UTC"}`,
		`{"daily_spending":1,"daily_spending":65000}`,
		`{"DAILY_SPENDING":65000}`,
		`{"daily_spending":65000}` + strings.Repeat(" ", 4096),
	} {
		t.Run(body, func(t *testing.T) {
			rec := savingsRequest(t, reader, &identity, body, "application/json")
			if rec.Code != http.StatusBadRequest || !strings.Contains(rec.Body.String(), `"code":"INVALID_SIMULATION"`) {
				t.Fatalf("bad body accepted: HTTP %d", rec.Code)
			}
		})
	}
	rec := savingsRequest(t, reader, &identity, `{"daily_spending":65000}`, "text/plain")
	if rec.Code != http.StatusBadRequest {
		t.Fatal("non-JSON content type accepted")
	}
}

func TestDailySpendingHandlerMissingIdentity(t *testing.T) {
	reader := savingsSummaryFunc(func(context.Context, string, string) (*domain.Summary, error) {
		t.Fatal("missing identity must not read account data")
		return nil, nil
	})
	for _, identity := range []*auth.Identity{nil, {}} {
		rec := savingsRequest(t, reader, identity, `{"daily_spending":65000}`, "application/json")
		if rec.Code != http.StatusUnauthorized || rec.Header().Get("WWW-Authenticate") != "Bearer" {
			t.Fatal("missing identity must fail closed")
		}
	}
}

func TestDailySpendingHandlerErrors(t *testing.T) {
	identity := auth.Identity{Account: auth.Account{ID: "account-owner"}}
	for _, tc := range []struct {
		name    string
		summary *domain.Summary
		err     error
		status  int
		code    string
	}{
		{"no active period", nil, nil, http.StatusConflict, "SETUP_REQUIRED"},
		{"storage error", nil, errors.New("private connection detail"), http.StatusInternalServerError, "SIMULATION_ERROR"},
		{"cancelled request", nil, context.Canceled, http.StatusInternalServerError, "SIMULATION_ERROR"},
		{"invalid stored period", &domain.Summary{Period: domain.Period{RemainingDays: 0}}, nil, http.StatusInternalServerError, "SIMULATION_ERROR"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			reader := savingsSummaryFunc(func(context.Context, string, string) (*domain.Summary, error) { return tc.summary, tc.err })
			rec := savingsRequest(t, reader, &identity, `{"daily_spending":65000}`, "application/json")
			if rec.Code != tc.status || !strings.Contains(rec.Body.String(), `"code":"`+tc.code+`"`) || strings.Contains(rec.Body.String(), "private") {
				t.Fatalf("unsafe or incorrect error: HTTP %d %s", rec.Code, rec.Body.String())
			}
		})
	}
}

func TestDailySpendingHandlerUsesSession(t *testing.T) {
	summary, err := demoSummary()
	if err != nil {
		t.Fatal(err)
	}
	identity := auth.Identity{Account: auth.Account{ID: "account-owner", Timezone: "Asia/Jayapura"}}
	calls := 0
	reader := savingsSummaryFunc(func(ctx context.Context, id, timezone string) (*domain.Summary, error) {
		calls++
		if id != identity.Account.ID || timezone != identity.Account.Timezone || ctx != t.Context() {
			t.Fatal("summary must use the session account and timezone")
		}
		return &summary, nil
	})
	rec := savingsRequest(t, reader, &identity, `{"daily_spending":65000}`, "application/json")
	var reply struct{ Data domain.SavingsSimulation }
	if rec.Code != http.StatusOK || json.Unmarshal(rec.Body.Bytes(), &reply) != nil || calls != 1 {
		t.Fatalf("unexpected response status=%d calls=%d", rec.Code, calls)
	}
	if reply.Data.AvailableFunds != 1_300_000 || reply.Data.SimulatedRunwayDays != 20 ||
		reply.Data.CurrentRunwayDays == nil || *reply.Data.CurrentRunwayDays != 16.25 ||
		reply.Data.SimulatedRunwayGapDays != 0 || !reply.Data.EnoughUntilNextIncome {
		t.Fatalf("unexpected simulation: %+v", reply.Data)
	}
}
