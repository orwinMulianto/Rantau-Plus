package assistant

import (
	"context"
	"errors"
	"strings"
	"testing"

	"rantauplus/backend/internal/domain/finance"
)

type readFinance func(context.Context, string, string) (*finance.Summary, error)

func (read readFinance) SummaryForAccount(ctx context.Context, id, timezone string) (*finance.Summary, error) {
	return read(ctx, id, timezone)
}

type guideChat func(context.Context, Request) (Answer, error)

func (chat guideChat) Chat(ctx context.Context, input Request) (Answer, error) {
	return chat(ctx, input)
}

func TestPersonalChatUsesFinancialSummary(t *testing.T) {
	reader := readFinance(func(_ context.Context, id, timezone string) (*finance.Summary, error) {
		if id != "account-1" || timezone != "Asia/Jakarta" {
			t.Fatalf("unexpected account context: %q, %q", id, timezone)
		}
		return &finance.Summary{
			Period: finance.Period{RemainingDays: 5}, AvailableFunds: 500_000,
			SafeToSpendDaily: 100_000, ProjectedBalance: 250_000,
		}, nil
	})
	ctx := context.Background()
	answer, err := personalChat(ctx, nil, reader, "account-1", "Asia/Jakarta", "Berapa Safe-to-Spend saya?")
	if err != nil || answer.Financial == nil || answer.Financial.SafeToSpendDaily != 100_000 {
		t.Fatalf("unexpected personal summary: %+v, %v", answer, err)
	}
	answer, err = personalChat(ctx, nil, reader, "account-1", "Asia/Jakarta", "Kalau beli barang Rp300 ribu, uangku masih cukup?")
	if err != nil || answer.Simulation == nil {
		t.Fatalf("unexpected purchase answer: %+v, %v", answer, err)
	}
	impact := *answer.Simulation
	if impact.AvailableAfter != 200_000 || impact.DailyLimitAfter != 40_000 || impact.ProjectedAfter != -50_000 ||
		!impact.EnoughFunds || !impact.ExceedsDailyLimit || len(answer.Actions) == 0 {
		t.Fatalf("unexpected impact: %+v", impact)
	}
	answer, err = personalChat(ctx, nil, reader, "account-1", "Asia/Jakarta", "Kalau Rp600.000?")
	if err != nil || answer.Simulation == nil || answer.Simulation.EnoughFunds || answer.Simulation.DailyLimitAfter != 0 {
		t.Fatalf("unexpected answer for insufficient funds: %+v, %v", answer, err)
	}
}

func TestSummaryAnswerStatesTodayFigures(t *testing.T) {
	for _, tc := range []struct {
		name                    string
		limit, spent, remaining int64
		want                    string
	}{
		{"belum belanja", 65_000, 0, 65_000, "Batas belanja hari ini Rp65.000 dan belum terpakai."},
		{"masih sisa", 56_500, 30_000, 26_500, "Batas belanja hari ini Rp56.500. Sudah terpakai Rp30.000, sisa Rp26.500."},
		{"terlewati", 65_000, 80_000, -15_000, "Batas belanja hari ini Rp65.000. Sudah terpakai Rp80.000, terlewati Rp15.000."},
	} {
		t.Run(tc.name, func(t *testing.T) {
			// Safe-to-Spend differs from today's locked limit once the user spent today.
			answer := summaryAnswer(finance.Summary{
				Period: finance.Period{RemainingDays: 20}, AvailableFunds: 1_100_000, SafeToSpendDaily: 55_000,
				DailyLimit: tc.limit, SpentToday: tc.spent, RemainingToday: tc.remaining, ProjectedBalance: 100_000,
			})
			if !strings.HasPrefix(answer.Answer, tc.want+" ") {
				t.Fatalf("answer = %q, want prefix %q", answer.Answer, tc.want)
			}
			f := answer.Financial
			if f == nil || f.DailyLimit != tc.limit || f.SpentToday != tc.spent || f.RemainingToday != tc.remaining || f.SafeToSpendDaily != 55_000 {
				t.Fatalf("financial = %+v", f)
			}
		})
	}
}

func TestTodayLimitQuestionReachesFinancialSummary(t *testing.T) {
	const question = "Berapa batas belanja hari ini?"
	reader := readFinance(func(context.Context, string, string) (*finance.Summary, error) {
		return &finance.Summary{Period: finance.Period{RemainingDays: 20}, AvailableFunds: 1_100_000, SafeToSpendDaily: 55_000,
			DailyLimit: 56_500, SpentToday: 30_000, RemainingToday: 26_500, ProjectedBalance: 100_000}, nil
	})
	check := func(t *testing.T, answer Answer, err error) {
		t.Helper()
		if err != nil || answer.Mode != "personal" || answer.Financial == nil || answer.Financial.RemainingToday != 26_500 ||
			!strings.Contains(answer.Answer, "sisa Rp26.500") {
			t.Fatalf("answer = %+v, err = %v", answer, err)
		}
	}
	t.Run("aturan lokal", func(t *testing.T) {
		answer, err := personalChat(context.Background(), nil, reader, "A", "Asia/Jakarta", question)
		check(t, answer, err)
	})
	t.Run("model tanpa tool", func(t *testing.T) {
		svc := NewService(scriptedPlanner{plan: func(PlanRequest) Plan { return Plan{Answer: "Coba cek dashboard ya."} }})
		answer, err := svc.converse(context.Background(), reader, "A", "s", "Asia/Jakarta", question, nil)
		check(t, answer, err)
	})
}

func TestPersonalChatGuideKeepsFinancialDataLocal(t *testing.T) {
	guide := NewService(guideChat(func(_ context.Context, input Request) (Answer, error) {
		if input != (Request{Skill: "finance", Message: "Safe-to-Spend"}) {
			t.Fatalf("unexpected guide request: %+v", input)
		}
		return Answer{Mode: "retrieval", Sources: []Source{{ID: "finance.safe-to-spend", Title: "Safe-to-Spend"}}}, nil
	}))
	answer, err := personalChat(context.Background(), guide, nil, "account-1", "Asia/Jakarta", "Apa itu Safe-to-Spend? Saya punya Rp1 juta.")
	if err != nil || len(answer.Sources) != 1 || answer.Financial != nil {
		t.Fatalf("unexpected guide answer: %+v, %v", answer, err)
	}
	_, err = personalChat(context.Background(), nil, nil, "account-1", "Asia/Jakarta", "Apa itu Safe-to-Spend?")
	if !errors.Is(err, errGuideUnavailable) {
		t.Fatalf("missing guide returned %v", err)
	}
}

func TestPersonalChatRequiresFinancialSetup(t *testing.T) {
	reader := readFinance(func(context.Context, string, string) (*finance.Summary, error) { return nil, nil })
	answer, err := personalChat(context.Background(), nil, reader, "account-1", "Asia/Jakarta", "Berapa Safe-to-Spend saya?")
	if err != nil || answer.Mode != "setup_required" || answer.Financial != nil {
		t.Fatalf("unexpected answer without setup: %+v, %v", answer, err)
	}
}

func TestPurchaseAmount(t *testing.T) {
	for input, want := range map[string]int64{
		"rp300.000": 300_000, "rp300 ribu": 300_000, "300rb": 300_000, "1,5 juta": 1_500_000,
		"0": 0, "-rp300.000": 0, "rp300.00": 0, "300rb atau 500rb": 0, "rp9.223.372.036.854.775.808": 0,
	} {
		if got := purchaseAmount(input); got != want {
			t.Errorf("purchaseAmount(%q) = %d, want %d", input, got, want)
		}
	}
}
