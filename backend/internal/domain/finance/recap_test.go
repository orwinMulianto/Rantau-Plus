package finance

import (
	"encoding/json"
	"errors"
	"math"
	"testing"
)

func recapExpense(id, date, categoryID, category string, amount int64, obligation bool) RecapTransaction {
	return RecapTransaction{
		ID: id, Type: "EXPENSE", Amount: amount, Date: date, Title: category,
		Category: RecapCategory{ID: categoryID, Name: category}, ObligationPayment: obligation,
	}
}

// weekExpenses is newest first, as the repository returns them.
func weekExpenses() []RecapTransaction {
	return []RecapTransaction{
		recapExpense("t1", "2026-12-07", "food", "Makanan & Minuman", 25_000, false),
		recapExpense("t2", "2026-12-06", "ride", "Transportasi", 15_000, false),
		recapExpense("t3", "2026-12-05", "bill", "Tagihan", 200_000, true),
		recapExpense("t4", "2026-12-05", "food", "Makanan & Minuman", 30_000, false),
		recapExpense("t5", "2026-12-03", "fun", "Hiburan", 50_000, false),
		recapExpense("t6", "2026-12-02", "food", "Makanan & Minuman", 20_000, false),
		recapExpense("t7", "2026-12-01", "ride", "Transportasi", 15_000, false),
	}
}

func TestBuildRecapLastSevenDays(t *testing.T) {
	recap, err := BuildRecap("2026-11-20", "2026-12-07", nil, weekExpenses())
	if err != nil {
		t.Fatal(err)
	}
	if recap.From != "2026-12-01" || recap.To != "2026-12-07" || recap.Days != 7 {
		t.Fatalf("window = %s..%s (%d days)", recap.From, recap.To, recap.Days)
	}
	// Obligation payments are reported apart: they were set aside before spending.
	if recap.TotalExpense != 155_000 || recap.TransactionCount != 6 || recap.ObligationTotal != 200_000 {
		t.Fatalf("totals = %+v", recap)
	}
	if recap.DailyAverage != 22_142 { // 155.000 / 7, rounded down like the summary average.
		t.Fatalf("daily average = %d", recap.DailyAverage)
	}
	want := []CategorySpending{
		{ID: "food", Name: "Makanan & Minuman", Amount: 75_000, Count: 3},
		{ID: "fun", Name: "Hiburan", Amount: 50_000, Count: 1},
		{ID: "ride", Name: "Transportasi", Amount: 30_000, Count: 2},
	}
	if len(recap.Categories) != len(want) {
		t.Fatalf("categories = %+v", recap.Categories)
	}
	for i := range want {
		if recap.Categories[i] != want[i] {
			t.Errorf("category %d = %+v, want %+v", i, recap.Categories[i], want[i])
		}
	}
	var recent []string
	for _, item := range recap.Recent {
		recent = append(recent, item.ID)
	}
	if got, _ := json.Marshal(recent); string(got) != `["t1","t2","t4","t5","t6"]` {
		t.Fatalf("recent = %s", got)
	}
	if recap.Category != nil {
		t.Fatalf("category = %+v", recap.Category)
	}
}

func TestBuildRecapStartsAtPeriodStart(t *testing.T) {
	recap, err := BuildRecap("2026-12-05", "2026-12-07", nil, weekExpenses()[:2])
	if err != nil {
		t.Fatal(err)
	}
	if recap.From != "2026-12-05" || recap.Days != 3 || recap.TotalExpense != 40_000 || recap.DailyAverage != 13_333 {
		t.Fatalf("recap = %+v", recap)
	}
	if _, err := BuildRecap("2026-12-05", "2026-12-07", nil, weekExpenses()[2:]); err == nil {
		t.Fatal("expenses before the period start were accepted")
	}
}

func TestBuildRecapForOneCategory(t *testing.T) {
	food := &RecapCategory{ID: "food", Name: "Makanan & Minuman"}
	all := weekExpenses()
	recap, err := BuildRecap("2026-11-20", "2026-12-07", food, []RecapTransaction{all[0], all[3], all[5]})
	if err != nil {
		t.Fatal(err)
	}
	if recap.Category == nil || *recap.Category != *food || recap.TotalExpense != 75_000 || recap.TransactionCount != 3 ||
		len(recap.Categories) != 1 || recap.DailyAverage != 10_714 {
		t.Fatalf("recap = %+v", recap)
	}
	if _, err := BuildRecap("2026-11-20", "2026-12-07", food, all[:2]); err == nil {
		t.Fatal("another category was accepted")
	}
}

func TestBuildRecapWithoutExpenses(t *testing.T) {
	recap, err := BuildRecap("2026-11-20", "2026-12-07", nil, nil)
	if err != nil {
		t.Fatal(err)
	}
	if recap.TotalExpense != 0 || recap.DailyAverage != 0 || recap.Categories == nil || recap.Recent == nil {
		t.Fatalf("recap = %+v", recap)
	}
	if body, _ := json.Marshal(recap); string(body) != `{"from":"2026-12-01","to":"2026-12-07","days":7,"total_expense":0,`+
		`"transaction_count":0,"daily_average":0,"obligation_total":0,"category":null,"categories":[]}` {
		t.Fatalf("json = %s", body)
	}
}

func TestBuildRecapRejectsInvalidInput(t *testing.T) {
	valid := recapExpense("t", "2026-12-07", "food", "Makanan & Minuman", 10_000, false)
	income := valid
	income.Type = "INCOME"
	zero := valid
	zero.Amount = 0
	future := valid
	future.Date = "2026-12-08"
	old := valid
	old.Date = "2026-11-30"
	badDate := valid
	badDate.Date = "07-12-2026"
	huge := valid
	huge.Amount = math.MaxInt64
	for name, tc := range map[string]struct {
		start, today string
		items        []RecapTransaction
	}{
		"income":          {"2026-11-20", "2026-12-07", []RecapTransaction{income}},
		"zero amount":     {"2026-11-20", "2026-12-07", []RecapTransaction{zero}},
		"after today":     {"2026-11-20", "2026-12-07", []RecapTransaction{future}},
		"before window":   {"2026-11-20", "2026-12-07", []RecapTransaction{old}},
		"bad date":        {"2026-11-20", "2026-12-07", []RecapTransaction{badDate}},
		"overflow":        {"2026-11-20", "2026-12-07", []RecapTransaction{huge, huge}},
		"today too early": {"2026-12-08", "2026-12-07", nil},
		"bad start":       {"2026-13-01", "2026-12-07", nil},
	} {
		if _, err := BuildRecap(tc.start, tc.today, nil, tc.items); err == nil {
			t.Errorf("%s: no error", name)
		} else if errors.Is(err, ErrUnknownCategory) {
			t.Errorf("%s: unexpected category error", name)
		}
	}
}
