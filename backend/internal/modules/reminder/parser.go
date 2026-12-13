package reminder

import (
	"bytes"
	"encoding/json"
	"io"
	"net/url"
	"regexp"
	"strconv"
	"time"
)

var timestampPattern = regexp.MustCompile(`^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,9})?(Z|[+-]([01][0-9]|2[0-3]):[0-5][0-9])$`)

// Decode one exact object; encoding/json alone permits duplicate keys.
func strictObject(reader io.Reader, allowed map[string]bool) (map[string]json.RawMessage, error) {
	decoder := json.NewDecoder(reader)
	token, err := decoder.Token()
	if err != nil || token != json.Delim('{') {
		return nil, errInvalid
	}
	fields := map[string]json.RawMessage{}
	for decoder.More() {
		token, err := decoder.Token()
		if err != nil {
			return nil, errInvalid
		}
		key, ok := token.(string)
		if !ok || !allowed[key] {
			return nil, errInvalid
		}
		if _, exists := fields[key]; exists {
			return nil, errInvalid
		}
		var raw json.RawMessage
		if decoder.Decode(&raw) != nil || bytes.Equal(bytes.TrimSpace(raw), []byte("null")) {
			return nil, errInvalid
		}
		fields[key] = raw
	}
	end, err := decoder.Token()
	if err != nil || end != json.Delim('}') {
		return nil, errInvalid
	}
	var extra any
	if decoder.Decode(&extra) != io.EOF {
		return nil, errInvalid
	}
	return fields, nil
}

func decodeCreate(reader io.Reader) (createInput, error) {
	fields, err := strictObject(reader, map[string]bool{"title": true, "category": true, "due_at": true, "lead_minutes": true})
	if err != nil || len(fields) != 4 {
		return createInput{}, errInvalid
	}
	var input createInput
	var due string
	if json.Unmarshal(fields["title"], &input.Title) != nil || json.Unmarshal(fields["category"], &input.Category) != nil || json.Unmarshal(fields["due_at"], &due) != nil || json.Unmarshal(fields["lead_minutes"], &input.LeadMinutes) != nil || !timestampPattern.MatchString(due) {
		return input, errInvalid
	}
	input.DueAt, err = time.Parse(time.RFC3339Nano, due)
	if err != nil || input.DueAt.Year() < 1 || input.DueAt.UTC().Year() < 1 || input.DueAt.UTC().Year() > 9999 {
		return input, errInvalid
	}
	return normalizeCreate(input)
}

func parseList(raw, user string) (listInput, error) {
	input := listInput{Limit: 50}
	if len(raw) > 4096 {
		return input, errInvalid
	}
	values, err := url.ParseQuery(raw)
	if err != nil {
		return input, errInvalid
	}
	for key, value := range values {
		if (key != "status" && key != "cursor" && key != "limit") || len(value) != 1 || value[0] == "" {
			return input, errInvalid
		}
	}
	input.Status = values.Get("status")
	if input.Status != "" && input.Status != "PENDING" && input.Status != "COMPLETED" {
		return input, errInvalid
	}
	if v, exists := values["limit"]; exists {
		for _, c := range v[0] {
			if c < '0' || c > '9' {
				return input, errInvalid
			}
		}
		input.Limit, err = strconv.Atoi(v[0])
		if err != nil || input.Limit < 1 || input.Limit > 100 {
			return input, errInvalid
		}
	}
	if token := values.Get("cursor"); token != "" {
		p, err := decodeCursor(token, user, input.Status)
		if err != nil {
			return input, errInvalid
		}
		input.After = &p
	}
	return input, nil
}
