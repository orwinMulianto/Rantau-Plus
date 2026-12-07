package food

import (
	"bytes"
	"context"
	"encoding/json"
	"testing"

	"rantauplus/backend/internal/modules/assistant"
)

func TestEmptySearchSerializesItemsAsArray(t *testing.T) {
	for _, cards := range [][]assistant.Place{nil, {}, {{Name: "expensive", PriceRange: money("101", 0, "IDR")}}} {
		result, err := NewService(&finderFake{places: cards}, limiterFake{}).Search(context.Background(), "acct", Query{RadiusMeters: 2000, Budget: int64ptr(100)})
		if err != nil {
			t.Fatal(err)
		}
		raw, err := json.Marshal(result)
		if err != nil || result.Items == nil || !bytes.Contains(raw, []byte(`"items":[]`)) {
			t.Fatalf("empty results must serialize as []: result=%+v json=%s err=%v", result, raw, err)
		}
	}
}

func TestNullAttributionsNormalizeToEmptyArray(t *testing.T) {
	for _, attrs := range []json.RawMessage{nil, json.RawMessage("null"), json.RawMessage(" \n null \t"), json.RawMessage("[]")} {
		result, err := NewService(&finderFake{places: []assistant.Place{{Name: "place", Attributions: attrs}}}, limiterFake{}).Search(context.Background(), "acct", Query{RadiusMeters: 2000})
		if err != nil {
			t.Fatalf("missing/null attribution must not reject an otherwise valid place: %v", err)
		}
		raw, err := json.Marshal(result)
		if err != nil || len(result.Items) != 1 || !bytes.Contains(raw, []byte(`"attributions":[]`)) {
			t.Fatalf("attributions should be []: %s err=%v", raw, err)
		}
	}
}
