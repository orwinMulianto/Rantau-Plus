package finance

import (
	"encoding/json"
	"strings"
	"testing"
)

func TestNormalizeObligation(t *testing.T) {
	const today = "2026-11-11"
	note, monthly := "  Indihome  ", "MONTHLY"
	got, err := normalizeObligation(obligationInput{Name: " Internet ", Amount: 100_000, DueDate: "2026-11-20", Note: &note, Frequency: &monthly}, today)
	if err != nil || got.Name != "Internet" || got.Note == nil || *got.Note != "Indihome" || got.Frequency == nil || *got.Frequency != "MONTHLY" {
		t.Fatalf("valid bill not normalized: %+v, %v", got, err)
	}
	blank := ""
	got, err = normalizeObligation(obligationInput{Name: "Kos", Amount: 1, DueDate: "2026-10-01", Note: &blank, Frequency: &blank}, today)
	if err != nil || got.Note != nil || got.Frequency != nil {
		t.Fatalf("an overdue one-off bill without a note must be valid: %+v, %v", got, err)
	}

	daily, long := "DAILY", strings.Repeat("a", 201)
	for name, input := range map[string]obligationInput{
		"empty name":      {Name: "  ", Amount: 1, DueDate: today},
		"long name":       {Name: strings.Repeat("a", 101), Amount: 1, DueDate: today},
		"zero amount":     {Name: "Kos", Amount: 0, DueDate: today},
		"missing date":    {Name: "Kos", Amount: 1},
		"invalid date":    {Name: "Kos", Amount: 1, DueDate: "2026-02-30"},
		"too far ahead":   {Name: "Kos", Amount: 1, DueDate: "2027-11-13"},
		"long note":       {Name: "Kos", Amount: 1, DueDate: today, Note: &long},
		"unknown repeats": {Name: "Kos", Amount: 1, DueDate: today, Frequency: &daily},
	} {
		if _, err := normalizeObligation(input, today); err == nil {
			t.Errorf("%s must be rejected", name)
		}
	}
}

func TestNextDueDate(t *testing.T) {
	for _, tc := range []struct{ due, frequency, want string }{
		{"2026-12-15", "MONTHLY", "2027-01-15"},
		{"2026-01-31", "MONTHLY", "2026-02-28"},
		{"2028-01-31", "MONTHLY", "2028-02-29"},
		{"2026-12-28", "WEEKLY", "2027-01-04"},
	} {
		if got := nextDueDate(tc.due, tc.frequency); got != tc.want {
			t.Errorf("%s %s: got %s, want %s", tc.due, tc.frequency, got, tc.want)
		}
	}
}

func TestObligationPatchFrequency(t *testing.T) {
	var patch obligationPatch
	if err := json.Unmarshal([]byte(`{"frequency": null}`), &patch); err != nil || !patch.Frequency.Set || patch.Frequency.Value != nil || patch.Note.Set {
		t.Fatalf("null frequency must clear it and leave the note: %+v, %v", patch, err)
	}
}
