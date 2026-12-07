package reminder

import (
	"encoding/base64"
	"strings"
	"testing"
	"time"
)

func TestDecodeCreateStrict(t *testing.T) {
	valid := `{"title":"Study","category":"STUDY","due_at":"2027-01-02T09:00:00+08:00","lead_minutes":0}`
	if _, err := decodeCreate(strings.NewReader(valid)); err != nil {
		t.Fatal(err)
	}
	for _, raw := range []string{"null", "[]", "{}", valid + " {}", strings.Replace(valid, `"lead_minutes":0`, `"lead_minutes":null`, 1), strings.Replace(valid, `"lead_minutes":0`, `"lead_minutes":0.0`, 1), strings.Replace(valid, `"lead_minutes":0`, `"lead_minutes":1e0`, 1), strings.Replace(valid, `"title":"Study"`, `"title":"A","title":"B"`, 1), strings.Replace(valid, `"title":"Study"`, `"title":"A","user_id":"other"`, 1), strings.Replace(valid, "+08:00", "", 1), strings.Replace(valid, "+08:00", "+24:00", 1), strings.Replace(valid, "+08:00", "+08:60", 1), strings.Replace(valid, "2027", "0000", 1)} {
		if _, err := decodeCreate(strings.NewReader(raw)); err == nil {
			t.Errorf("invalid body accepted: %s", raw)
		}
	}
}

func TestNormalizeTimePrecisionAndBoundaries(t *testing.T) {
	input := createInput{Title: "Study", Category: "STUDY", DueAt: time.Date(2027, 1, 2, 12, 0, 0, 123456789, time.FixedZone("offset", 8*3600)), LeadMinutes: 15}
	got, err := normalizeCreate(input)
	if err != nil {
		t.Fatal(err)
	}
	if got.DueAt.Location() != time.UTC || got.DueAt.Nanosecond() != 123456000 {
		t.Fatalf("time not canonical for PostgreSQL replay: %v", got.DueAt)
	}
	now := got.DueAt.Add(-15 * time.Minute)
	if validateNewTime(got, now, "Asia/Jayapura") == nil {
		t.Fatal("notification time exactly now must fail")
	}
	if err := validateNewTime(got, now.Add(-time.Microsecond), "Asia/Makassar"); err != nil {
		t.Fatal(err)
	}
	if validateNewTime(got, now, "not-a-zone") == nil {
		t.Fatal("invalid zone accepted")
	}
}

func TestCursorRejectsDuplicateFields(t *testing.T) {
	raw := `{"user_id":"5d6f8a26-90a8-4b0e-a763-564b5b534d7a","status":"COMPLETED","status":"PENDING","due_at":"2027-01-02T00:00:00Z","id":"73c66ea8-b684-4fca-90df-10b5ae86926a"}`
	if _, err := decodeCursor(base64.RawURLEncoding.EncodeToString([]byte(raw)), "5d6f8a26-90a8-4b0e-a763-564b5b534d7a", "PENDING"); err == nil {
		t.Fatal("duplicate cursor field accepted")
	}
}
