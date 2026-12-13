package finance

import "testing"

func TestMatchExpenseCategory(t *testing.T) {
	items := []categoryItem{
		{ID: "food", Name: "Makanan & Minuman", Type: "EXPENSE"},
		{ID: "ride", Name: "Transportasi", Type: "EXPENSE"},
		{ID: "net", Name: "Internet & Pulsa", Type: "EXPENSE"},
		{ID: "kos", Name: "Kos & Tempat Tinggal", Type: "EXPENSE"},
		{ID: "other", Name: "Lainnya", Type: "EXPENSE"},
		{ID: "other-in", Name: "Lainnya", Type: "INCOME"},
		{ID: "home", Name: "Kiriman Orang Tua", Type: "INCOME"},
	}
	for query, want := range map[string]string{
		"Makanan & Minuman": "food", " makanan ": "food", "makan": "food", "minuman": "food",
		"transport": "ride", "pulsa": "net", "kos": "kos", "LAINNYA": "other",
		"Kiriman Orang Tua": "", "ma": "", "": "", "hiburan": "",
	} {
		got := ""
		if item := matchExpenseCategory(items, query); item != nil {
			got = item.ID
		}
		if got != want {
			t.Errorf("matchExpenseCategory(%q) = %q, want %q", query, got, want)
		}
	}

	// A partial name that fits two categories is ambiguous; the full name is not.
	items = append(items, categoryItem{ID: "lunch", Name: "Makan Siang", Type: "EXPENSE"})
	if item := matchExpenseCategory(items, "makan"); item != nil {
		t.Errorf("ambiguous name matched %+v", item)
	}
	if item := matchExpenseCategory(items, "makan siang"); item == nil || item.ID != "lunch" {
		t.Errorf("full name matched %+v", item)
	}
}
