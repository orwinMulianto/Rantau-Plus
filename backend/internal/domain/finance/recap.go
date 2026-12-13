package finance

import (
	"cmp"
	"errors"
	"math"
	"slices"
	"time"
)

// RecapDays is the length of the spending recap, today included.
const RecapDays = 7

// recapRecentLimit caps the transactions shown under a recap.
const recapRecentLimit = 5

// ErrUnknownCategory means the requested recap category is not one of the
// user's expense categories.
var ErrUnknownCategory = errors.New("kategori pengeluaran tidak ditemukan")

type RecapCategory struct {
	ID   string `json:"id"`
	Name string `json:"name"`
}

// RecapTransaction is one expense, in the shape of the transactions API.
type RecapTransaction struct {
	ID                string        `json:"id"`
	Type              string        `json:"type"`
	Amount            int64         `json:"amount"`
	Date              string        `json:"date"`
	Note              *string       `json:"note"`
	Title             string        `json:"title"`
	Category          RecapCategory `json:"category"`
	ObligationPayment bool          `json:"obligation_payment"`
}

// CategorySpending is the recap total of one category.
type CategorySpending struct {
	ID     string `json:"id"`
	Name   string `json:"name"`
	Amount int64  `json:"amount"`
	Count  int64  `json:"count"`
}

// Recap summarizes recorded expenses from From through To. Obligation payments
// are kept out of every figure except ObligationTotal: their funds were set
// aside as unpaid obligations, so they are not spending the user can cut.
type Recap struct {
	From             string             `json:"from"`
	To               string             `json:"to"`
	Days             int64              `json:"days"`
	TotalExpense     int64              `json:"total_expense"`
	TransactionCount int64              `json:"transaction_count"`
	DailyAverage     int64              `json:"daily_average"` // TotalExpense / Days, rounded down.
	ObligationTotal  int64              `json:"obligation_total"`
	Category         *RecapCategory     `json:"category"` // Set when the recap covers one category.
	Categories       []CategorySpending `json:"categories"`
	// Recent holds the newest expenses; the assistant sends them as its own field.
	Recent []RecapTransaction `json:"-"`
}

// RecapStart returns the first day of the recap ending today: RecapDays days
// back, but never before the period start.
func RecapStart(periodStart, today string) (string, error) {
	start, startErr := time.Parse(dateLayout, periodStart)
	end, endErr := time.Parse(dateLayout, today)
	if startErr != nil || endErr != nil || end.Before(start) {
		return "", errors.New("tanggal rekap tidak valid")
	}
	from := end.AddDate(0, 0, 1-RecapDays)
	if from.Before(start) {
		from = start
	}
	return from.Format(dateLayout), nil
}

// BuildRecap totals the expenses of the recap window. expenses must be the
// window's expenses, newest first, all of category when it is set.
func BuildRecap(periodStart, today string, category *RecapCategory, expenses []RecapTransaction) (Recap, error) {
	from, err := RecapStart(periodStart, today)
	if err != nil {
		return Recap{}, err
	}
	first, _ := time.Parse(dateLayout, from)
	last, _ := time.Parse(dateLayout, today)
	recap := Recap{
		From: from, To: today, Days: int64(last.Sub(first).Hours()/24) + 1,
		Categories: []CategorySpending{}, Recent: []RecapTransaction{},
	}
	if category != nil {
		chosen := *category
		recap.Category = &chosen
	}

	index := map[string]int{}
	for _, item := range expenses {
		date, err := time.Parse(dateLayout, item.Date)
		if err != nil || date.Before(first) || date.After(last) {
			return Recap{}, errors.New("tanggal pengeluaran di luar rentang rekap")
		}
		if item.Type != "EXPENSE" || item.Amount <= 0 || (category != nil && item.Category.ID != category.ID) {
			return Recap{}, errors.New("data pengeluaran rekap tidak valid")
		}
		if item.ObligationPayment {
			if item.Amount > math.MaxInt64-recap.ObligationTotal {
				return Recap{}, errors.New("total pengeluaran melebihi rentang rupiah yang didukung")
			}
			recap.ObligationTotal += item.Amount
			continue
		}
		if item.Amount > math.MaxInt64-recap.TotalExpense {
			return Recap{}, errors.New("total pengeluaran melebihi rentang rupiah yang didukung")
		}
		recap.TotalExpense += item.Amount
		recap.TransactionCount++
		i, ok := index[item.Category.ID]
		if !ok {
			i = len(recap.Categories)
			index[item.Category.ID] = i
			recap.Categories = append(recap.Categories, CategorySpending{ID: item.Category.ID, Name: item.Category.Name})
		}
		recap.Categories[i].Amount += item.Amount // Never above TotalExpense, so it cannot overflow.
		recap.Categories[i].Count++
		if len(recap.Recent) < recapRecentLimit {
			recap.Recent = append(recap.Recent, item)
		}
	}
	slices.SortStableFunc(recap.Categories, func(a, b CategorySpending) int {
		return cmp.Or(cmp.Compare(b.Amount, a.Amount), cmp.Compare(a.Name, b.Name), cmp.Compare(a.ID, b.ID))
	})
	recap.DailyAverage = recap.TotalExpense / recap.Days
	return recap, nil
}
