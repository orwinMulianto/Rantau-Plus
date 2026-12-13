package assistant

import (
	"context"
	"encoding/json"
	"errors"
	"slices"
	"strings"
	"testing"

	"rantauplus/backend/internal/domain/finance"
)

type recapFinance struct {
	readFinance
	recap func(category string) (*finance.Recap, error)
}

func (r recapFinance) SpendingRecapForAccount(_ context.Context, account, timezone, category string) (*finance.Recap, error) {
	if account != "A" || timezone != "Asia/Jakarta" {
		return nil, errors.New("unexpected identity")
	}
	return r.recap(category)
}

// weekReader records each requested category in asked.
func weekReader(asked *[]string) recapFinance {
	return recapFinance{
		readFinance: func(context.Context, string, string) (*finance.Summary, error) {
			return &finance.Summary{Period: finance.Period{RemainingDays: 10}, AvailableFunds: 1_000_000, SafeToSpendDaily: 100_000, ProjectedBalance: 1_000_000}, nil
		},
		recap: func(category string) (*finance.Recap, error) {
			*asked = append(*asked, category)
			return weekRecap(category)
		},
	}
}

type failingPlanner struct{ ChatClient }

func (failingPlanner) Plan(context.Context, PlanRequest) (Plan, error) {
	return Plan{}, errors.New("offline")
}

func weekRecap(category string) (*finance.Recap, error) {
	recap := &finance.Recap{
		From: "2026-12-01", To: "2026-12-07", Days: 7, TotalExpense: 155_000, TransactionCount: 6,
		DailyAverage: 22_142, ObligationTotal: 200_000,
		Categories: []finance.CategorySpending{
			{ID: "food", Name: "Makanan & Minuman", Amount: 75_000, Count: 3},
			{ID: "fun", Name: "Hiburan", Amount: 50_000, Count: 1},
			{ID: "ride", Name: "Transportasi", Amount: 30_000, Count: 2},
			{ID: "net", Name: "Internet & Pulsa", Amount: 10_000, Count: 1},
		},
		Recent: []finance.RecapTransaction{{ID: "t1", Type: "EXPENSE", Amount: 25_000, Date: "2026-12-07", Title: "Kopi",
			Category: finance.RecapCategory{ID: "food", Name: "Makanan & Minuman"}}},
	}
	switch strings.ToLower(category) {
	case "":
	case "makanan & minuman", "makan":
		recap.Category = &finance.RecapCategory{ID: "food", Name: "Makanan & Minuman"}
		recap.TotalExpense, recap.TransactionCount, recap.DailyAverage, recap.ObligationTotal = 75_000, 3, 10_714, 0
		recap.Categories = recap.Categories[:1]
	default:
		return nil, finance.ErrUnknownCategory
	}
	return recap, nil
}

func TestCompanionRecapUsesGoFigures(t *testing.T) {
	var asked []string
	reader := weekReader(&asked)
	plans := map[string]Plan{
		"Ringkasan 7 hari":            {Tool: "spending_recap", Arguments: json.RawMessage(`{"category":"Hiburan"}`)},
		"Rekap pengeluaran seminggu":  {Answer: "Pengeluaranmu seminggu sekitar Rp500.000."},
		"Aku ingin lebih hemat":       {Tool: "financial_summary", Arguments: json.RawMessage(`{}`)},
		"Rekap Makan 7 hari":          {Tool: "spending_recap", Arguments: json.RawMessage(`{"category":"Makan"}`)},
		"Rekap Kopi Senja 7 hari":     {Tool: "spending_recap", Arguments: json.RawMessage(`{"category":"Kopi Senja"}`)},
		"Gimana pengeluaranku?":       {Answer: "Pengeluaranmu Rp300.000, masih aman."},
		"Pengeluaran itu apa sih?":    {Answer: "Pengeluaran adalah uang yang keluar."},
		"Rekap dengan argumen asing?": {Tool: "spending_recap", Arguments: json.RawMessage(`{"days":30}`)},
	}
	svc := NewService(scriptedPlanner{plan: func(in PlanRequest) Plan { return plans[in.Message] }})
	ask := func(message string) (Answer, error) {
		asked = nil
		return svc.converse(context.Background(), reader, "A", message, "Asia/Jakarta", message, nil)
	}

	reply, err := ask("Ringkasan 7 hari")
	if err != nil || reply.Mode != "recap" || reply.Title != "Ringkasan 7 hari" || reply.Recap == nil ||
		!slices.Equal(asked, []string{""}) || len(reply.Transactions) != 1 ||
		!slices.Equal(reply.Suggestions, []string{"Aku ingin lebih hemat"}) {
		t.Fatalf("overall recap = %+v, asked %q, err %v", reply, asked, err)
	}
	for _, want := range []string{"1–7 Des", "Rp155.000", "6 transaksi", "Rp22.142/hari", "Makanan & Minuman (Rp75.000)", "Rp200.000"} {
		if !strings.Contains(reply.Answer, want) {
			t.Errorf("answer %q lacks %q", reply.Answer, want)
		}
	}

	// Recap requests reach the finance engine even when the model answers alone.
	if reply, err := ask("Rekap pengeluaran seminggu"); err != nil || reply.Mode != "recap" || strings.Contains(reply.Answer, "500.000") {
		t.Errorf("free recap answer = %+v, %v", reply, err)
	}

	reply, err = ask("Aku ingin lebih hemat")
	if err != nil || reply.Mode != "recap" || reply.Title != "Mau hemat di mana?" || !slices.Equal(reply.Suggestions, []string{
		"Rekap Makanan & Minuman 7 hari", "Rekap Hiburan 7 hari", "Rekap Transportasi 7 hari",
	}) || len(reply.Transactions) != 0 {
		t.Fatalf("saving reply = %+v, %v", reply, err)
	}

	reply, err = ask("Rekap Makan 7 hari")
	if err != nil || reply.Title != "Rekap Makanan & Minuman 7 hari" || !slices.Equal(asked, []string{"Makan"}) ||
		!strings.Contains(reply.Answer, "Rp75.000") || !strings.Contains(reply.Answer, "Rp10.714/hari") {
		t.Fatalf("category recap = %+v, asked %q, err %v", reply, asked, err)
	}

	reply, err = ask("Rekap Kopi Senja 7 hari")
	if err != nil || !slices.Equal(asked, []string{"Kopi Senja", ""}) || reply.Recap == nil || reply.Recap.Category != nil ||
		!strings.HasPrefix(reply.Answer, "Kategori itu belum ada") {
		t.Fatalf("unknown category = %+v, asked %q, err %v", reply, asked, err)
	}

	// A figure the model invents about the user's spending never reaches the user.
	if reply, err := ask("Gimana pengeluaranku?"); err != nil || reply.Mode != "personal" || strings.Contains(reply.Answer, "300.000") {
		t.Errorf("invented spending = %+v, %v", reply, err)
	}
	if reply, err := ask("Pengeluaran itu apa sih?"); err != nil || reply.Mode != "conversation" {
		t.Errorf("concept answer was replaced: %+v, %v", reply, err)
	}
	if _, err := ask("Rekap dengan argumen asing?"); !errors.Is(err, errModel) {
		t.Errorf("unknown argument err = %v", err)
	}
}

func TestCompanionRecapIgnoresCategoryUserDidNotName(t *testing.T) {
	var asked []string
	reader := weekReader(&asked)
	svc := NewService(nil)
	in := PlanRequest{Message: "Rekap pengeluaranku dong"}
	reply, err := svc.execute(context.Background(), reader, "A", "Asia/Jakarta", in, nil,
		Plan{Tool: "spending_recap", Arguments: json.RawMessage(`{"category":"Makanan & Minuman"}`)})
	if err != nil || !slices.Equal(asked, []string{""}) || reply.Recap.Category != nil {
		t.Fatalf("reply = %+v, asked %q, err %v", reply, asked, err)
	}
}

func TestRecapFallbackWithoutModel(t *testing.T) {
	var asked []string
	reader := weekReader(&asked)
	svc := NewService(failingPlanner{})
	ask := func(message string) Answer {
		t.Helper()
		asked = nil
		reply, err := svc.converse(context.Background(), reader, "A", "s", "Asia/Jakarta", message, nil)
		if err != nil {
			t.Fatalf("%q: %v", message, err)
		}
		return reply
	}
	if reply := ask("Ringkasan 7 hari"); reply.Mode != "recap" || !slices.Equal(asked, []string{""}) {
		t.Errorf("overall = %+v, asked %q", reply, asked)
	}
	if reply := ask("Rekap Makanan & Minuman 7 hari"); reply.Recap.Category == nil || !slices.Equal(asked, []string{"makanan & minuman"}) {
		t.Errorf("category = %+v, asked %q", reply, asked)
	}
	if reply := ask("Rekap pengeluaran 7 hari"); reply.Recap.Category != nil || !slices.Equal(asked, []string{""}) {
		t.Errorf("generic word = %+v, asked %q", reply, asked)
	}
	if reply := ask("Aku mau lebih hemat"); reply.Title != "Mau hemat di mana?" || len(reply.Suggestions) != 3 {
		t.Errorf("saving = %+v", reply)
	}
	// Other budget questions keep their summary answer.
	if reply := ask("Berapa dana tersedia aku?"); reply.Mode == "recap" {
		t.Errorf("summary question became a recap: %+v", reply)
	}
}

func TestRecapEdgeCases(t *testing.T) {
	ctx := context.Background()
	noSetup := recapFinance{recap: func(string) (*finance.Recap, error) { return nil, nil }}
	if reply, err := spendingRecap(ctx, noSetup, "A", "Asia/Jakarta", "", false); err != nil || reply.Mode != "setup_required" {
		t.Errorf("without setup = %+v, %v", reply, err)
	}
	plain := readFinance(func(context.Context, string, string) (*finance.Summary, error) { return nil, nil })
	if reply, err := spendingRecap(ctx, plain, "A", "Asia/Jakarta", "", false); err != nil || reply.Mode != "recap_unavailable" {
		t.Errorf("reader without recap = %+v, %v", reply, err)
	}
	broken := recapFinance{recap: func(string) (*finance.Recap, error) { return nil, errors.New("db") }}
	if _, err := spendingRecap(ctx, broken, "A", "Asia/Jakarta", "", false); err == nil {
		t.Error("database error was hidden")
	}
	empty := recapFinance{recap: func(string) (*finance.Recap, error) {
		return &finance.Recap{From: "2026-12-05", To: "2026-12-07", Days: 3, ObligationTotal: 50_000,
			Categories: []finance.CategorySpending{}, Recent: []finance.RecapTransaction{}}, nil
	}}
	reply, err := spendingRecap(ctx, empty, "A", "Asia/Jakarta", "", false)
	if err != nil || reply.Title != "Ringkasan 3 hari" || len(reply.Suggestions) != 0 ||
		!strings.Contains(reply.Answer, "Belum ada pengeluaran tercatat pada 5–7 Des") ||
		!strings.Contains(reply.Answer, "awal periode") || !strings.Contains(reply.Answer, "Rp50.000") {
		t.Errorf("empty recap = %+v, %v", reply, err)
	}
	if reply, _ := spendingRecap(ctx, empty, "A", "Asia/Jakarta", "", true); len(reply.Suggestions) != 0 || !strings.Contains(reply.Answer, "Belum ada pengeluaran") {
		t.Errorf("empty saving = %+v", reply)
	}
}

func TestRecapText(t *testing.T) {
	for input, want := range map[[2]string]string{
		{"2026-12-01", "2026-12-07"}: "1–7 Des",
		{"2026-11-28", "2026-12-04"}: "28 Nov–4 Des",
		{"2026-12-31", "2027-01-06"}: "31 Des 2026–6 Jan 2027",
		{"2026-12-07", "2026-12-07"}: "7 Des",
	} {
		if got := dateSpan(input[0], input[1]); got != want {
			t.Errorf("dateSpan(%v) = %q, want %q", input, got, want)
		}
	}
	for amount, want := range map[int64]string{0: "Rp0", 999: "Rp999", 1_300_000: "Rp1.300.000", -65_000: "-Rp65.000"} {
		if got := rupiah(amount); got != want {
			t.Errorf("rupiah(%d) = %q, want %q", amount, got, want)
		}
	}
}
