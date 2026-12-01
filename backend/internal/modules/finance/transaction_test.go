package finance

import (
	"encoding/json"
	"strings"
	"testing"
)

const testCategory = "6f9619ff-8b86-d011-b42d-00c04fc964ff"

func TestNormalizeTransaction(t *testing.T) {
	const today = "2026-11-11"
	note := "  Makan siang  "
	got, err := normalizeTransaction(transactionInput{Type: "EXPENSE", Amount: 25_000, CategoryID: strings.ToUpper(testCategory), Note: &note}, today)
	if err != nil || got.Date != today || got.CategoryID != testCategory || got.Note == nil || *got.Note != "Makan siang" {
		t.Fatalf("transaksi valid tidak dinormalisasi: %+v, %v", got, err)
	}
	blank := "   "
	got, err = normalizeTransaction(transactionInput{Type: "INCOME", Amount: 1, CategoryID: testCategory, Date: "2026-11-01", Note: &blank}, today)
	if err != nil || got.Note != nil || got.Date != "2026-11-01" {
		t.Fatalf("catatan kosong harus menjadi null: %+v, %v", got, err)
	}

	long := strings.Repeat("a", 201)
	for name, input := range map[string]transactionInput{
		"jenis salah":    {Type: "expense", Amount: 1, CategoryID: testCategory},
		"nominal nol":    {Type: "EXPENSE", Amount: 0, CategoryID: testCategory},
		"kategori salah": {Type: "EXPENSE", Amount: 1, CategoryID: "makan"},
		"tanggal salah":  {Type: "EXPENSE", Amount: 1, CategoryID: testCategory, Date: "2026-02-30"},
		"masa depan":     {Type: "EXPENSE", Amount: 1, CategoryID: testCategory, Date: "2026-11-12"},
		"catatan 201":    {Type: "EXPENSE", Amount: 1, CategoryID: testCategory, Note: &long},
	} {
		if _, err := normalizeTransaction(input, today); err == nil {
			t.Errorf("%s harus ditolak", name)
		}
	}
}

func TestParseAmountQuery(t *testing.T) {
	for query, want := range map[string]int64{"25000": 25_000, "25.000": 25_000, "Rp25.000": 25_000, "rp 1.500.000": 1_500_000} {
		if got, ok := parseAmountQuery(query); !ok || got != want {
			t.Errorf("%q dibaca %d, %v; ingin %d", query, got, ok, want)
		}
	}
	for _, query := range []string{"", "Rp", "makan", "25,5", "25k", "99999999999999999999"} {
		if _, ok := parseAmountQuery(query); ok {
			t.Errorf("%q tidak boleh dibaca sebagai nominal", query)
		}
	}
}

func TestParseTransactionFilter(t *testing.T) {
	filter, err := parseTransactionFilter("EXPENSE", testCategory, " Rp25.000 ", "2")
	if err != nil || filter.Text != "Rp25.000" || filter.Amount == nil || *filter.Amount != 25_000 || filter.Page != 2 {
		t.Fatalf("filter valid tidak terbaca: %+v, %v", filter, err)
	}
	for _, bad := range [][4]string{{"OTHER", "", "", ""}, {"", "x", "", ""}, {"", "", strings.Repeat("a", 101), ""}, {"", "", "", "0"}} {
		if _, err := parseTransactionFilter(bad[0], bad[1], bad[2], bad[3]); err == nil {
			t.Errorf("filter %v harus ditolak", bad)
		}
	}
}

func TestTransactionPatchNote(t *testing.T) {
	for body, want := range map[string]bool{`{"amount": 1}`: false, `{"note": null}`: true, `{"note": "Bensin"}`: true} {
		var patch transactionPatch
		if err := json.Unmarshal([]byte(body), &patch); err != nil || patch.Note.Set != want {
			t.Errorf("%s: note set %v, want %v (%v)", body, patch.Note.Set, want, err)
		}
	}
}

func TestTransactionTitle(t *testing.T) {
	note := "Makan siang"
	if transactionTitle(&note, "Makanan & Minuman") != note || transactionTitle(nil, "Transportasi") != "Transportasi" {
		t.Fatal("judul harus dari catatan, atau nama kategori tanpa catatan")
	}
}
