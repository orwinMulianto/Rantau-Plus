package finance

import (
	"errors"
	"math/big"
	"time"
)

// DaySpending is one day of the Runway chart, in rupiah.
type DaySpending struct {
	Date             string `json:"date"`
	Amount           int64  `json:"amount"`            // All expenses that day, including obligation payments.
	ObligationAmount int64  `json:"obligation_amount"` // The part of Amount that paid obligations.
}

// Runway holds what the Runway detail screen shows.
type Runway struct {
	Summary       Summary       `json:"summary"`
	RunwayGapDays *float64      `json:"runway_gap_days"` // Runway minus remaining days; null without expenses.
	DailySpending []DaySpending `json:"daily_spending"`  // One row per elapsed day, oldest first.
}

// BuildRunway adds the runway gap and one row per elapsed day to summary.
// recorded lists only days with expenses, and must add up to summary.Expenses.
func BuildRunway(summary Summary, recorded []DaySpending) (Runway, error) {
	start, err := time.Parse(dateLayout, summary.Period.StartDate)
	if err != nil || summary.Period.ElapsedDays < 1 || summary.Period.RemainingDays < 1 {
		return Runway{}, errors.New("periode ringkasan tidak valid")
	}
	days := make([]DaySpending, summary.Period.ElapsedDays)
	index := make(map[string]int, len(days))
	for i := range days {
		date := start.AddDate(0, 0, i).Format(dateLayout)
		days[i] = DaySpending{Date: date}
		index[date] = i
	}

	seen := make(map[string]bool, len(recorded))
	var total int64
	for _, day := range recorded {
		i, ok := index[day.Date]
		if !ok || seen[day.Date] {
			return Runway{}, errors.New("tanggal pengeluaran di luar periode atau berulang")
		}
		if day.Amount <= 0 || day.ObligationAmount < 0 || day.ObligationAmount > day.Amount {
			return Runway{}, errors.New("nominal pengeluaran harian tidak valid")
		}
		// Comparing before adding also rules out int64 overflow.
		if day.Amount > summary.Expenses-total {
			return Runway{}, errors.New("pengeluaran harian tidak cocok dengan ringkasan")
		}
		seen[day.Date] = true
		total += day.Amount
		days[i] = day
	}
	if total != summary.Expenses {
		return Runway{}, errors.New("pengeluaran harian tidak cocok dengan ringkasan")
	}

	result := Runway{Summary: summary, DailySpending: days}
	if summary.Expenses > 0 {
		// Gap = available × elapsed / expenses − remaining, without rounding in between.
		gap := new(big.Int).Mul(big.NewInt(summary.AvailableFunds), big.NewInt(summary.Period.ElapsedDays))
		gap.Sub(gap, new(big.Int).Mul(big.NewInt(summary.Period.RemainingDays), big.NewInt(summary.Expenses)))
		value, _ := new(big.Rat).SetFrac(gap, big.NewInt(summary.Expenses)).Float64()
		result.RunwayGapDays = &value
	}
	return result, nil
}
