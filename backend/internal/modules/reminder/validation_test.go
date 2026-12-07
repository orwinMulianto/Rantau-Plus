package reminder

import (
	"testing"
	"time"
)

func TestNormalizeCreateRequiresCanonicalTitleAndAllowedLead(t *testing.T) {
	due := time.Date(2027, 1, 2, 3, 4, 5, 0, time.FixedZone("offset", 7*60*60))
	got, err := normalizeCreate(createInput{Title: "  Bayar kos  ", Category: "FINANCE", DueAt: due, LeadMinutes: 15})
	if err != nil || got.Title != "Bayar kos" || got.DueAt.UTC().Hour() != 20 {
		t.Fatalf("normalizeCreate() = %#v, %v", got, err)
	}
	for _, input := range []createInput{
		{Title: " \t", Category: "OTHER", DueAt: due, LeadMinutes: 0},
		{Title: "bad\ntitle", Category: "OTHER", DueAt: due, LeadMinutes: 0},
		{Title: "ok", Category: "OTHER", DueAt: due, LeadMinutes: 1},
		{Title: "ok", Category: "INVALID", DueAt: due, LeadMinutes: 0},
	} {
		if _, err := normalizeCreate(input); err == nil {
			t.Errorf("normalizeCreate(%#v) accepted invalid input", input)
		}
	}
}

func TestReminderCursorBindsAccountAndFilter(t *testing.T) {
	position := cursorPosition{UserID: "5d6f8a26-90a8-4b0e-a763-564b5b534d7a", Status: "PENDING", DueAt: time.Date(2027, 1, 2, 0, 0, 0, 0, time.UTC), ID: "73c66ea8-b684-4fca-90df-10b5ae86926a"}
	token, err := encodeCursor(position)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := decodeCursor(token, position.UserID, position.Status); err != nil {
		t.Fatalf("valid cursor rejected: %v", err)
	}
	if _, err := decodeCursor(token, "7d6f8a26-90a8-4b0e-a763-564b5b534d7a", position.Status); err == nil {
		t.Fatal("cursor accepted for another account")
	}
	if _, err := decodeCursor(token, position.UserID, "COMPLETED"); err == nil {
		t.Fatal("cursor accepted for another filter")
	}
}
