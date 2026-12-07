package auth

import (
	"encoding/json"
	"io"
	"net/http"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"github.com/gin-gonic/gin"
)

// Decode exact partial fields: null is not a request to erase an existing value.
func decodeProfile(reader io.Reader) (map[string]string, error) {
	decoder := json.NewDecoder(reader)
	token, err := decoder.Token()
	if err != nil || token != json.Delim('{') {
		return nil, errInput
	}
	patch := map[string]string{}
	for decoder.More() {
		token, err := decoder.Token()
		if err != nil {
			return nil, errInput
		}
		key, ok := token.(string)
		if !ok || (key != "name" && key != "city" && key != "timezone") {
			return nil, errInput
		}
		if _, exists := patch[key]; exists {
			return nil, errInput
		}
		var raw json.RawMessage
		var value string
		if decoder.Decode(&raw) != nil || len(raw) == 0 || raw[0] != '"' || json.Unmarshal(raw, &value) != nil {
			return nil, errInput
		}
		value = strings.TrimSpace(value)
		if value == "" || utf8.RuneCountInString(value) > 100 || strings.IndexFunc(value, unicode.IsControl) >= 0 {
			return nil, errInput
		}
		if key == "timezone" {
			// Local and OS-specific zone files must not depend on the API host.
			if value != "UTC" && !strings.Contains(value, "/") {
				return nil, errInput
			}
			if _, err := time.LoadLocation(value); err != nil {
				return nil, errInput
			}
		}
		patch[key] = value
	}
	end, err := decoder.Token()
	if err != nil || end != json.Delim('}') || len(patch) == 0 {
		return nil, errInput
	}
	var extra any
	if decoder.Decode(&extra) != io.EOF {
		return nil, errInput
	}
	return patch, nil
}

func (s *Service) profileHandler(c *gin.Context) {
	if c.ContentType() != "application/json" {
		c.JSON(http.StatusUnsupportedMediaType, gin.H{"error": gin.H{"code": "INVALID_PROFILE", "message": "Kirim profil sebagai JSON."}})
		return
	}
	c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, 4096)
	patch, err := decodeProfile(c.Request.Body)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": gin.H{"code": "INVALID_PROFILE", "message": "Periksa nama, kota, dan zona waktu profil."}})
		return
	}
	identity, ok := SessionIdentity(c)
	if !ok {
		fail(c, errSession)
		return
	}
	if err := s.Allow(c.Request.Context(), "profile-update:user", identity.Account.ID, time.Minute, 10); err != nil {
		fail(c, err)
		return
	}
	account, err := s.repo.updateProfile(c.Request.Context(), identity.Account.ID, patch)
	respond(c, account, err)
}
