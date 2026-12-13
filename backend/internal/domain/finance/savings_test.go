package finance

import (
	"encoding/json"
	"math"
	"reflect"
	"testing"
)

func TestSimulateDailySpendingDeficit(t *testing.T) {
	result, err := SimulateDailySpending(Summary{AvailableFunds: -100, Period: Period{RemainingDays: 20}}, 65_000)
	if err != nil {
		t.Fatal(err)
	}
	if result.AvailableFunds != -100 || result.SimulatedRunwayDays != 0 || result.SimulatedRunwayGapDays != -20 || result.EnoughUntilNextIncome {
		t.Fatalf("defisit harus menghasilkan nol hari tanpa menghilangkan nominal asli: %+v", result)
	}
}

func TestSimulateDailySpendingValidation(t *testing.T) {
	for _, tc := range []struct {
		name        string
		daily, days int64
	}{
		{"zero budget", 0, 20}, {"negative budget", -1, 20},
		{"zero days", 65_000, 0}, {"negative days", 65_000, -1},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if _, err := SimulateDailySpending(Summary{AvailableFunds: 1_300_000, Period: Period{RemainingDays: tc.days}}, tc.daily); err == nil {
				t.Fatal("input tidak valid harus ditolak")
			}
		})
	}
}

func TestSimulateDailySpendingBudgets(t *testing.T) {
	for _, tc := range []struct {
		name               string
		funds, daily, days int64
		runway, gap        float64
		enough             bool
	}{
		{"lower budget", 1_300_000, 50_000, 20, 26, 6, true},
		{"higher budget", 1_300_000, 100_000, 20, 13, -7, false},
		{"zero funds", 0, 65_000, 20, 0, -20, false},
		{"fractional days", 100, 3, 30, 100.0 / 3, 10.0 / 3, true},
		{"one rupiah short", 129, 65, 2, 129.0 / 65, -1.0 / 65, false},
		{"large product overflow", math.MaxInt64, math.MaxInt64, 2, 1, -1, false},
		{"float rounds boundary", math.MaxInt64 - 1, math.MaxInt64, 1, 1, -1.0 / float64(math.MaxInt64), false},
		{"exact large boundary", math.MaxInt64, math.MaxInt64, 1, 1, 0, true},
		{"minimum int funds", math.MinInt64, 1, 20, 0, -20, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			summary := Summary{Currency: "IDR", AvailableFunds: tc.funds, Period: Period{RemainingDays: tc.days}}
			result, err := SimulateDailySpending(summary, tc.daily)
			if err != nil {
				t.Fatal(err)
			}
			if result.SimulatedRunwayDays != tc.runway || result.SimulatedRunwayGapDays != tc.gap || result.EnoughUntilNextIncome != tc.enough {
				t.Fatalf("hasil tidak sesuai: %+v; expected runway=%v gap=%v enough=%v", result, tc.runway, tc.gap, tc.enough)
			}
			if result.CurrentRunwayDays != nil || result.CurrentRunwayGapDays != nil {
				t.Fatal("runway historis kosong harus tetap null")
			}
			if _, err := json.Marshal(result); err != nil {
				t.Fatal(err)
			}
		})
	}
}

func TestSimulateDailySpendingDoesNotMutateSummary(t *testing.T) {
	current := 16.25
	summary := Summary{Currency: "IDR", AvailableFunds: 1_300_000, RunwayDays: &current, Period: Period{RemainingDays: 20}}
	before := summary
	result, err := SimulateDailySpending(summary, 65_000)
	if err != nil {
		t.Fatal(err)
	}
	if !reflect.DeepEqual(before, summary) || current != 16.25 {
		t.Fatal("simulasi mengubah masukan")
	}
	*result.CurrentRunwayDays = 999
	if current != 16.25 {
		t.Fatal("hasil berbagi pointer dengan masukan")
	}
}

func TestSimulateDailySpendingRejectsNegativeBudget(t *testing.T) {
	_, err := SimulateDailySpending(Summary{AvailableFunds: 1_300_000, Period: Period{RemainingDays: 20}}, -1)
	if err == nil {
		t.Fatal("belanja harian negatif harus ditolak")
	}
}

func TestSimulateDailySpendingDemo(t *testing.T) {
	summary, err := Calculate(Snapshot{
		StartDate: "2026-11-02", NextIncomeDate: "2026-12-01", AsOfDate: "2026-11-11",
		OpeningBalance: 2_300_000, IncomeReceived: 200_000, Expenses: 800_000,
		UnpaidObligations: 250_000, Reserve: 150_000,
	})
	if err != nil {
		t.Fatal(err)
	}
	result, err := SimulateDailySpending(summary, 65_000)
	if err != nil {
		t.Fatal(err)
	}
	if result.Currency != "IDR" || result.AvailableFunds != 1_300_000 ||
		result.DailySpending != 65_000 || result.RemainingDays != 20 ||
		result.SimulatedRunwayDays != 20 || result.SimulatedRunwayGapDays != 0 ||
		!result.EnoughUntilNextIncome {
		t.Fatalf("hasil simulasi demo tidak sesuai: %+v", result)
	}
	if result.CurrentRunwayDays == nil || *result.CurrentRunwayDays != 16.25 ||
		result.CurrentRunwayGapDays == nil || *result.CurrentRunwayGapDays != -3.75 {
		t.Fatalf("perbandingan runway sekarang tidak sesuai: %+v", result)
	}
}
