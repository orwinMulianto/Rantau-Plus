package assistant

import (
	"context"
	"encoding/json"
	"strings"
	"testing"

	"rantauplus/backend/internal/domain/finance"
)

type scriptedPlanner struct {
	ChatClient
	plan func(PlanRequest) Plan
}

func (p scriptedPlanner) Plan(_ context.Context, in PlanRequest) (Plan, error) {
	return p.plan(in), nil
}

func TestCompanionBudgetUsesSessionAndUserAmounts(t *testing.T) {
	svc := NewService(scriptedPlanner{plan: func(in PlanRequest) Plan {
		switch in.Message {
		case "Aku mau siapkan Rp50 ribu untuk kado":
			return Plan{Answer: "Kadonya untuk siapa?"}
		case "Kalau aku jajan 25k juga masih cukup?":
			if len(in.History) != 2 {
				t.Fatalf("history = %+v", in.History)
			}
			return Plan{Tool: "simulate_purchase", Arguments: json.RawMessage(`{"amounts":[50000,25000]}`)}
		default:
			if len(in.History) != 0 {
				t.Fatal("cross-session chat history")
			}
			return Plan{Tool: "simulate_purchase", Arguments: json.RawMessage(`{"amounts":[50000]}`)}
		}
	}})
	reader := readFinance(func(_ context.Context, id, tz string) (*finance.Summary, error) {
		if id != "A" || tz != "Asia/Jakarta" {
			t.Fatalf("unexpected identity %q %q", id, tz)
		}
		return &finance.Summary{Period: finance.Period{RemainingDays: 10}, AvailableFunds: 1000000, SafeToSpendDaily: 100000, ProjectedBalance: 1000000}, nil
	})
	ctx := context.Background()
	if _, err := svc.converse(ctx, reader, "A", "first", "Asia/Jakarta", "Aku mau siapkan Rp50 ribu untuk kado", nil); err != nil {
		t.Fatal(err)
	}
	reply, err := svc.converse(ctx, reader, "A", "first", "Asia/Jakarta", "Kalau aku jajan 25k juga masih cukup?", nil)
	if err != nil || reply.Simulation == nil || reply.Simulation.Amount != 75000 || reply.Simulation.DailyLimitAfter != 92500 {
		t.Fatalf("reply = %+v, err = %v", reply, err)
	}
	other, err := svc.converse(ctx, nil, "B", "second", "UTC", "Kalau aku beli itu?", nil)
	if err != nil || other.Mode != "needs_amount" {
		t.Fatalf("unexpected invented amount: %+v %v", other, err)
	}
}

func TestCompanionReplacesInventedAccountFigures(t *testing.T) {
	answers := map[string]string{
		"Berapa sisa uangku sekarang?":      "Dana tersedia kamu Rp50.000, jadi hemat ya.",
		"Apa itu Safe-to-Spend?":            "Safe-to-Spend adalah batas harian, misalnya Rp65.000 per hari.",
		"Ide kado Rp100 ribu apa ya?":       "Coba buku atau tanaman hias sekitar Rp100 ribu.",
		"Uangku tinggal Rp50 ribu, sedih":   "Uangmu tinggal Rp50 ribu memang berat. Aku dengar kok.",
		"Gimana cara jaga saldo tetap aman": "Catat pengeluaran dan sisihkan dana cadangan dulu.",
	}
	var guideTopics []string
	svc := NewService(scriptedPlanner{
		ChatClient: guideChat(func(_ context.Context, in Request) (Answer, error) {
			guideTopics = append(guideTopics, in.Message)
			return Answer{Skill: "finance", Mode: "retrieval", Answer: "Panduan " + in.Message}, nil
		}),
		plan: func(in PlanRequest) Plan { return Plan{Answer: answers[in.Message]} },
	})
	reader := readFinance(func(context.Context, string, string) (*finance.Summary, error) {
		return &finance.Summary{Period: finance.Period{RemainingDays: 10}, AvailableFunds: 1_000_000, SafeToSpendDaily: 100_000, ProjectedBalance: 1_000_000}, nil
	})
	ask := func(message string) Answer {
		t.Helper()
		reply, err := svc.converse(context.Background(), reader, "A", message, "Asia/Jakarta", message, nil)
		if err != nil {
			t.Fatalf("%q: %v", message, err)
		}
		return reply
	}

	if reply := ask("Berapa sisa uangku sekarang?"); reply.Financial == nil || reply.Financial.AvailableFunds != 1_000_000 || strings.Contains(reply.Answer, "50.000") {
		t.Errorf("invented balance reached the user: %+v", reply)
	}
	if reply := ask("Apa itu Safe-to-Spend?"); reply.Mode != "retrieval" || len(guideTopics) != 1 || guideTopics[0] != "Safe-to-Spend" {
		t.Errorf("concept question did not use the guide: %+v, topics %v", reply, guideTopics)
	}
	for _, message := range []string{"Ide kado Rp100 ribu apa ya?", "Uangku tinggal Rp50 ribu, sedih", "Gimana cara jaga saldo tetap aman"} {
		if reply := ask(message); reply.Mode != "conversation" || reply.Answer != answers[message] {
			t.Errorf("%q: safe answer was replaced: %+v", message, reply)
		}
	}
}

func TestCompanionRejectsUnknownToolAndInventedLocation(t *testing.T) {
	svc := NewService(nil)
	in := PlanRequest{Message: "Cari tempat makan dekat sini."}
	_, err := svc.execute(context.Background(), nil, "A", "Asia/Jakarta", in, nil, Plan{Tool: "other"})
	if err != errModel {
		t.Fatalf("unknown tool err = %v", err)
	}
	reply, err := svc.execute(context.Background(), nil, "A", "Asia/Jakarta", in, nil, Plan{Tool: "find_food", Arguments: json.RawMessage(`{"area":"Surabaya"}`)})
	if err != nil || reply.Mode != "needs_location" {
		t.Fatalf("location = %+v %v", reply, err)
	}
}
