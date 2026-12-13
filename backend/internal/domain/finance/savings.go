package finance

import (
	"errors"
	"math/big"
)

type SavingsSimulation struct {
	Currency               string   `json:"currency"`
	AvailableFunds         int64    `json:"available_funds"`
	DailySpending          int64    `json:"daily_spending"`
	RemainingDays          int64    `json:"remaining_days"`
	CurrentRunwayDays      *float64 `json:"current_runway_days"`
	CurrentRunwayGapDays   *float64 `json:"current_runway_gap_days"`
	SimulatedRunwayDays    float64  `json:"simulated_runway_days"`
	SimulatedRunwayGapDays float64  `json:"simulated_runway_gap_days"`
	EnoughUntilNextIncome  bool     `json:"enough_until_next_income"`
}

// SimulateDailySpending previews a daily budget without changing the financial summary.
func SimulateDailySpending(summary Summary, dailySpending int64) (SavingsSimulation, error) {
	remaining := summary.Period.RemainingDays
	if dailySpending <= 0 || remaining <= 0 {
		return SavingsSimulation{}, errors.New("belanja harian dan sisa hari harus lebih dari nol")
	}
	runway := big.NewRat(max(summary.AvailableFunds, 0), dailySpending)
	simulated, _ := runway.Float64()
	gap, _ := new(big.Rat).Sub(runway, big.NewRat(remaining, 1)).Float64()
	result := SavingsSimulation{
		Currency: summary.Currency, AvailableFunds: summary.AvailableFunds,
		DailySpending: dailySpending, RemainingDays: remaining,
		SimulatedRunwayDays: simulated, SimulatedRunwayGapDays: gap,
		EnoughUntilNextIncome: summary.AvailableFunds > 0 && dailySpending <= summary.AvailableFunds/remaining,
	}
	if summary.RunwayDays != nil {
		current := *summary.RunwayDays
		currentGap := current - float64(remaining)
		result.CurrentRunwayDays, result.CurrentRunwayGapDays = &current, &currentGap
	}
	return result, nil
}
