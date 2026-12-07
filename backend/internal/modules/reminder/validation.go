package reminder

import (
	"bytes"
	"encoding/base64"
	"encoding/json"
	"errors"

	"strings"
	"time"
	"unicode"
	"unicode/utf8"
)

var errInvalid = errors.New("invalid reminder")

type createInput struct {
	Title       string
	Category    string
	DueAt       time.Time
	LeadMinutes int
}

type cursorPosition struct {
	UserID string    `json:"user_id"`
	Status string    `json:"status"`
	DueAt  time.Time `json:"due_at"`
	ID     string    `json:"id"`
}

func normalizeCreate(in createInput) (createInput, error) {
	in.Title = strings.TrimSpace(in.Title)
	if n := utf8.RuneCountInString(in.Title); n < 1 || n > 100 || strings.IndexFunc(in.Title, unicode.IsControl) >= 0 {
		return in, errInvalid
	}
	switch in.Category {
	case "FINANCE", "STUDY", "HEALTH", "DAILY", "OTHER":
	default:
		return in, errInvalid
	}
	switch in.LeadMinutes {
	case 0, 15, 60, 1440:
	default:
		return in, errInvalid
	}
	if in.DueAt.IsZero() || in.DueAt.UTC().Year() < 1 || in.DueAt.UTC().Year() > 9999 {
		return in, errInvalid
	}
	in.DueAt = in.DueAt.UTC().Truncate(time.Microsecond)
	return in, nil
}

func encodeCursor(p cursorPosition) (string, error) {
	b, err := json.Marshal(p)
	if err != nil {
		return "", err
	}
	return base64.RawURLEncoding.EncodeToString(b), nil
}
func decodeCursor(token, user, status string) (cursorPosition, error) {
	var p cursorPosition
	b, err := base64.RawURLEncoding.DecodeString(token)
	if err != nil || base64.RawURLEncoding.EncodeToString(b) != token {
		return p, errInvalid
	}
	fields, err := strictObject(bytes.NewReader(b), map[string]bool{"user_id": true, "status": true, "due_at": true, "id": true})
	if err != nil || len(fields) != 4 {
		return p, errInvalid
	}
	if json.Unmarshal(b, &p) != nil || !validUUID(p.UserID) || !validUUID(p.ID) || p.DueAt.IsZero() || p.DueAt.Year() < 1 || p.DueAt.Year() > 9999 || p.DueAt.Nanosecond()%1000 != 0 || p.UserID != user || p.Status != status {
		return cursorPosition{}, errInvalid
	}
	return p, nil
}
