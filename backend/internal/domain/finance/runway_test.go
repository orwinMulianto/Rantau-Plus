package finance

import (
	"encoding/json"
	"strings"
	"testing"
)

// demoSummary is the official demo: Rp1.300.000 available, 20 days left,
// Rp800.000 spent over 10 days, runway 16,25 days.
func demoSummary(t *testing.T) Summary {
	t.Helper()
	summary, err := Calculate(Snapshot{
		StartDate: "2026-11-02", NextIncomeDate: "2026-12-01", AsOfDate: "2026-11-11",
		OpeningBalance: 2_300_000, IncomeReceived: 200_000, Expenses: 800_000,
		UnpaidObligations: 250_000, Reserve: 150_000,
	})
	if err != nil {
		t.Fatal(err)
	}
	return summary
}

func TestBuildRunwayDemo(t *testing.T) {
	summary := demoSummary(t)
	result, err := BuildRunway(summary, []DaySpending{
		{Date: "2026-11-03", Amount: 500_000, ObligationAmount: 250_000},
		{Date: "2026-11-11", Amount: 300_000},
	})
	if err != nil {
		t.Fatal(err)
	}
	if result.RunwayGapDays == nil || *result.RunwayGapDays != -3.75 {
		t.Fatalf("selisih runway demo harus -3,75 hari: %v", result.RunwayGapDays)
	}
	if result.Summary.AvailableFunds != 1_300_000 || result.Summary.RunwayDays == nil || *result.Summary.RunwayDays != 16.25 {
		t.Fatalf("ringkasan harus diteruskan apa adanya: %+v", result.Summary)
	}
	if len(result.DailySpending) != 10 {
		t.Fatalf("harus ada satu baris per hari berjalan (10), dapat %d", len(result.DailySpending))
	}
	want := map[string]DaySpending{
		"2026-11-03": {Date: "2026-11-03", Amount: 500_000, ObligationAmount: 250_000},
		"2026-11-11": {Date: "2026-11-11", Amount: 300_000},
	}
	for index, day := range result.DailySpending {
		date := "2026-11-" + []string{"02", "03", "04", "05", "06", "07", "08", "09", "10", "11"}[index]
		expected, ok := want[date]
		if !ok {
			expected = DaySpending{Date: date}
		}
		if day != expected {
			t.Fatalf("hari ke-%d: dapat %+v, harus %+v", index+1, day, expected)
		}
	}
}

func TestBuildRunwayWithoutExpenses(t *testing.T) {
	summary, err := Calculate(Snapshot{
		StartDate: "2026-11-30", NextIncomeDate: "2026-12-20", AsOfDate: "2026-12-01",
		OpeningBalance: 1_000_000,
	})
	if err != nil {
		t.Fatal(err)
	}
	result, err := BuildRunway(summary, nil)
	if err != nil {
		t.Fatal(err)
	}
	if result.RunwayGapDays != nil {
		t.Fatal("selisih runway harus null jika belum ada pengeluaran")
	}
	if len(result.DailySpending) != 2 || result.DailySpending[0] != (DaySpending{Date: "2026-11-30"}) ||
		result.DailySpending[1] != (DaySpending{Date: "2026-12-01"}) {
		t.Fatalf("hari kosong harus tetap muncul dengan nilai 0: %+v", result.DailySpending)
	}
	raw, err := json.Marshal(result)
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(raw), `"runway_gap_days":null`) || !strings.Contains(string(raw), `"obligation_amount":0`) {
		t.Fatalf("bentuk JSON tidak sesuai kontrak: %s", raw)
	}
}

func TestBuildRunwayGapExact(t *testing.T) {
	for _, tc := range []struct {
		name     string
		snapshot Snapshot
		want     float64
	}{
		// Runway 1.000.000 × 3 / 700.000 = 30/7 hari, sisa 29 hari: selisih −173/7,
		// dihitung tanpa pembulatan antara.
		{"fractional", Snapshot{StartDate: "2026-12-01", NextIncomeDate: "2027-01-01", AsOfDate: "2026-12-03",
			OpeningBalance: 1_700_000, Expenses: 700_000}, -173.0 / 7},
		// Dana tersedia −50.000, runway −1 hari, sisa 9 hari.
		{"deficit", Snapshot{StartDate: "2026-12-01", NextIncomeDate: "2026-12-11", AsOfDate: "2026-12-02",
			OpeningBalance: 100_000, Expenses: 100_000, UnpaidObligations: 50_000}, -10},
	} {
		t.Run(tc.name, func(t *testing.T) {
			summary, err := Calculate(tc.snapshot)
			if err != nil {
				t.Fatal(err)
			}
			result, err := BuildRunway(summary, []DaySpending{{Date: tc.snapshot.StartDate, Amount: tc.snapshot.Expenses}})
			if err != nil {
				t.Fatal(err)
			}
			if result.RunwayGapDays == nil || *result.RunwayGapDays != tc.want {
				t.Fatalf("selisih harus %v, dapat %v", tc.want, result.RunwayGapDays)
			}
		})
	}
}

func TestBuildRunwayRejectsInconsistentDays(t *testing.T) {
	for name, days := range map[string][]DaySpending{
		"before period":         {{Date: "2026-11-01", Amount: 800_000}},
		"after today":           {{Date: "2026-11-12", Amount: 800_000}},
		"invalid date":          {{Date: "2026-11-3", Amount: 800_000}},
		"duplicate date":        {{Date: "2026-11-03", Amount: 400_000}, {Date: "2026-11-03", Amount: 400_000}},
		"negative amount":       {{Date: "2026-11-03", Amount: 900_000}, {Date: "2026-11-04", Amount: -100_000}},
		"obligation over total": {{Date: "2026-11-03", Amount: 800_000, ObligationAmount: 800_001}},
		"negative obligation":   {{Date: "2026-11-03", Amount: 800_000, ObligationAmount: -1}},
		"total mismatch":        {{Date: "2026-11-03", Amount: 799_999}},
	} {
		t.Run(name, func(t *testing.T) {
			if _, err := BuildRunway(demoSummary(t), days); err == nil {
				t.Fatal("data harian yang tidak cocok dengan ringkasan harus ditolak")
			}
		})
	}
}

func TestBuildRunwayDoesNotMutateInput(t *testing.T) {
	days := []DaySpending{{Date: "2026-11-11", Amount: 300_000}, {Date: "2026-11-03", Amount: 500_000}}
	result, err := BuildRunway(demoSummary(t), days)
	if err != nil {
		t.Fatal(err)
	}
	if days[0].Date != "2026-11-11" || days[1].Date != "2026-11-03" {
		t.Fatal("urutan masukan berubah")
	}
	result.DailySpending[1].Amount = 1
	if days[1].Amount != 500_000 {
		t.Fatal("hasil berbagi memori dengan masukan")
	}
}
